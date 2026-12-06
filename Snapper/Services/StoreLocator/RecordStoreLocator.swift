import CoreLocation
import Logging
import MapKit

struct MapKitRecordStoreLocator: RecordStoreLocating {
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
  ) async throws -> [RecordStoreCandidate] {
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

    // Execute all searches concurrently.
    let results = try await withThrowingTaskGroup(
      of: Result<[RecordStoreCandidate], any Error>.self,
      returning: [[RecordStoreCandidate]].self,
    ) { group in
      for query in Self.searchQueries {
        group.addTask {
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

            return .success(candidates)
          } catch let error as MKError where error.code == .placemarkNotFound {
            return .success([])
          } catch is CancellationError {
            throw CancellationError()
          } catch {
            // Preserve partial results for ordinary search failures.
            try Task.checkCancellation()

            logger.error(
              "Record store search failed.",
              metadata: [
                "query": "\(query)",
                "error": "\(error)",
              ],
            )

            return .failure(error)
          }
        }
      }

      var results: [[RecordStoreCandidate]] = []
      var firstError: (any Error)?

      for try await result in group {
        switch result {
        case .success(let candidates):
          results.append(candidates)

        case .failure(let error):
          firstError = firstError ?? error
        }
      }

      if results.allSatisfy(\.isEmpty), let firstError {
        throw firstError
      }

      return results
    }

    try Task.checkCancellation()

    // Merge and deduplicate.
    var seen = Set<String>()
    var unique: [RecordStoreCandidate] = []

    for candidate in results.flatMap({ $0 }) {
      let keys = candidate.alternatePlaceIds.union([candidate.id])
      if seen.isDisjoint(with: keys) {
        unique.append(candidate)
      }
      seen.formUnion(keys)
    }

    // Closest first.
    let nearby =
      unique
      .sorted {
        $0.distance(from: location) < $1.distance(from: location)
      }
      .prefix(limit)
      .map { $0 }

    logger.info(
      "Nearby record store search completed.",
      metadata: [
        "total_results": "\(results.flatMap { $0 }.count)",
        "unique_results": "\(unique.count)",
        "returned_results": "\(nearby.count)",
      ],
    )

    return nearby
  }

  func resolve(placeId: String) async throws -> RecordStoreCandidate? {
    guard let identifier = MKMapItem.Identifier(rawValue: placeId) else {
      return nil
    }

    do {
      let request = MKMapItemRequest(mapItemIdentifier: identifier)
      let item = try await request.mapItem

      return Self.makeCandidate(for: item, resolvedPlaceId: placeId)
    } catch let error as MKError where error.code == .placemarkNotFound {
      return nil
    }
  }

  private static func search(
    query: String,
    region: MKCoordinateRegion,
    center: CLLocation,
    radius: CLLocationDistance,
  ) async throws -> [RecordStoreCandidate] {
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = query
    request.resultTypes = .pointOfInterest
    request.region = region

    let response = try await MKLocalSearch(request: request).start()
    try Task.checkCancellation()

    return response.mapItems.compactMap { item in
      let distance = center.distance(from: item.location)
      guard distance <= radius else { return nil }
      return makeCandidate(for: item)
    }
  }

  private static func makeCandidate(
    for item: MKMapItem,
    resolvedPlaceId: String? = nil,
  ) -> RecordStoreCandidate {
    let placeId = item.identifier?.rawValue ?? resolvedPlaceId
    let id = placeId ?? makeId(name: item.name, location: item.location)

    return RecordStoreCandidate(
      id: id,
      placeId: placeId,
      alternatePlaceIds: Set(item.alternateIdentifiers.map(\.rawValue)),

      name: item.name ?? "Unknown store",
      latitude: item.location.coordinate.latitude,
      longitude: item.location.coordinate.longitude,
      phoneNumber: item.phoneNumber,
      website: item.url,
      address: item.address?.fullAddress,
    )
  }

  private static func makeId(
    name: String?,
    location: CLLocation,
  ) -> String {
    let normalizedName = (name ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()

    return [
      normalizedName,
      String((location.coordinate.latitude * 100_000).rounded()),
      String((location.coordinate.longitude * 100_000).rounded()),
    ]
    .joined(separator: "|")
  }
}

extension RecordStoreLocating where Self == MapKitRecordStoreLocator {
  static var live: Self { Self() }

  static func live(_ logger: Logger = .current) -> Self {
    Self(logger: logger)
  }
}

#if DEBUG
import Playgrounds

#Playground("Locate") {
  let logger: Logger = .preview("playground")
  let locator: RecordStoreLocating = .live(logger)
  let location: LocationStub = .newYork

  _ = try await locator.locate(
    near: location.location,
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
