import CoreLocation
import Logging
import MapKit

struct MapKitRecordStoreLocator: RecordStoreLocating {
  @MainActor
  private final class ResultsCollector {
    var items: [MKMapItem] = []
    var error: (any Error)?
  }

  private static let searchQueries = [
    "record stores",
    "vinyl record shops",
    "used music and record stores",
  ]

  init(logger: Logger = .current) {
    self.logger = logger
  }

  private let logger: Logger

  func locate(
    near location: CLLocation,
    within radius: Measurement<UnitLength>,
    limit: Int,
  ) async throws -> [MKMapItem] {
    guard limit > 0 else { return [] }

    let radiusInMeters = radius.converted(to: .meters).value

    guard
      radiusInMeters.isFinite,
      radiusInMeters > 0
    else { return [] }

    let region = MKCoordinateRegion(
      center: location.coordinate,
      latitudinalMeters: radiusInMeters * 2,
      longitudinalMeters: radiusInMeters * 2,
    )

    logger.debug(
      "Searching for nearby record stores.",
      metadata: [
        "radius_meters": "\(radiusInMeters)",
        "limit": "\(limit)",
        "query_count": "\(Self.searchQueries.count)",
      ],
    )

    // The requests overlap while their non-Sendable map items stay on the main actor.
    let collector = ResultsCollector()

    try await withThrowingTaskGroup(of: Void.self) { group in
      for query in Self.searchQueries {
        group.addTask { @MainActor @Sendable in
          try Task.checkCancellation()

          do {
            let candidates = try await Self.search(
              query: query,
              region: region,
              center: location,
              radius: radiusInMeters,
            )

            logger.debug(
              "Record store search completed.",
              metadata: [
                "query": "\(query)",
                "result_count": "\(candidates.count)",
              ],
            )

            collector.items.append(contentsOf: candidates)
          } catch let error as MKError where error.code == .placemarkNotFound {
            try Task.checkCancellation()
          } catch is CancellationError {
            throw CancellationError()
          } catch {
            // Preserve partial results for ordinary search failures.
            try Task.checkCancellation()

            collector.error = collector.error ?? error

            logger.error(
              "Record store search failed.",
              error: error,
              metadata: [
                "query": "\(query)",
                "error": "\(error)",
              ],
            )
          }
        }
      }

      for try await _ in group {}
    }

    try Task.checkCancellation()

    if collector.items.isEmpty, let error = collector.error {
      throw error
    }

    let items = collector.items

    // Merge and deduplicate.
    var seen = Set<String>()
    var unique: [MKMapItem] = []

    for candidate in items {
      let keys =
        Set(candidate.alternateIdentifiers.map(\.rawValue)).union([candidate.stableId])

      if seen.isDisjoint(with: keys) {
        unique.append(candidate)
      }

      seen.formUnion(keys)
    }

    // Closest first.
    let nearby =
      unique
      .sorted {
        $0.location.distance(from: location) < $1.location.distance(from: location)
      }
      .prefix(limit)
      .map { $0 }

    logger.info(
      "Nearby record store search completed.",
      metadata: [
        "total_results": "\(items.count)",
        "unique_results": "\(unique.count)",
        "returned_results": "\(nearby.count)",
      ],
    )

    return nearby
  }

  func resolve(placeId: String) async throws -> MKMapItem? {
    guard let identifier = MKMapItem.Identifier(rawValue: placeId) else {
      return nil
    }

    do {
      let request = MKMapItemRequest(mapItemIdentifier: identifier)
      return try await request.mapItem
    } catch let error as MKError where error.code == .placemarkNotFound {
      return nil
    }
  }

  private static func search(
    query: String,
    region: MKCoordinateRegion,
    center: CLLocation,
    radius: CLLocationDistance,
  ) async throws -> [MKMapItem] {
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = query
    // request.pointOfInterestFilter = .init(including: [.store])
    request.resultTypes = .pointOfInterest
    request.region = region

    let response = try await MKLocalSearch(request: request).start()
    try Task.checkCancellation()

    return response.mapItems.filter { item in
      center.distance(from: item.location) <= radius
    }
  }
}

extension RecordStoreLocating where Self == MapKitRecordStoreLocator {
  static var live: Self {
    Self()
  }

  static func live(_ logger: Logger = .current) -> Self {
    Self(logger: logger)
  }
}

#if DEBUG
import Playgrounds

#Playground("Locate") {
  let logger: Logger = .preview("playground")
  let locator: RecordStoreLocating = .live(logger)
  let location: CLLocation = .newYork

  _ = try await locator.locate(
    near: location,
    within: .kilometers(5),
    limit: 10,
  )
}
#Playground("Resolve") {
  let placeId = "I6B0E6322BBEA1248"
  let locator: RecordStoreLocating = .live

  _ = try await locator.resolve(
    placeId: placeId
  )
}
#endif
