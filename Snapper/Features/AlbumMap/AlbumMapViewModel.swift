import Logging
import MapKit
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AlbumSpatialViewModel {
  enum Mode: String, Identifiable, CaseIterable {
    case albums
    case stores

    var id: String { rawValue }

    var resource: LocalizedStringResource {
      switch self {
      case .albums: "Albums"
      case .stores: "Stores"
      }
    }

    var icon: String {
      switch self {
      case .albums: "music.note.square.stack.fill"
      case .stores: "storefront"
      }
    }
  }

  enum StoreLabel {
    case name(String)
    case multiple
  }

  enum EmptyState {
    case noAlbums
    case noStores
  }

  var mode: Mode = .albums
  var position: MapCameraPosition = .automatic

  var selectedSnap: Snap?
  var selectedCluster: MapCluster<MapClusterItem>?

  private var logger: Logger
  private var context: ModelContext
  private var locator: RecordStoreLocating

  private var resolvedStores: [String: MKMapItem] = [:]

  init(
    logger: Logger = .current,
    context: ModelContext,
    storeLocator: RecordStoreLocating,
  ) {
    self.logger = logger
    self.context = context
    self.locator = storeLocator
  }

  var descriptor: FetchDescriptor<Snap> {
    let predicate: Predicate<Snap>

    switch mode {
    case .albums:
      predicate = #Predicate { snap in
        snap.latitude != nil && snap.longitude != nil
      }

    case .stores:
      predicate = #Predicate { snap in
        snap.storePlaceId != nil
      }
    }

    let sortBy: [SortDescriptor<Snap>] = [
      .init(\.capturedAt, order: .reverse)
    ]

    return .init(
      predicate: predicate,
      sortBy: sortBy,
    )
  }

  var albumCount: Int {
    context.getCount(for: Snap.self)
  }

  var filteredCount: Int {
    context.getCount(using: descriptor)
  }

  var emptyState: EmptyState? {
    if albumCount == 0 {
      return .noAlbums
    }

    if filteredCount == 0 {
      return .noStores
    }

    return nil
  }

  func resolveStores(for placeIds: Set<String>) async {
    let maxConcurrentRequests = 3

    let pending = placeIds.filter {
      resolvedStores[$0] == nil
    }

    await withTaskGroup(of: Void.self) { group in
      for (index, placeId) in pending.enumerated() {
        if index >= maxConcurrentRequests {
          _ = await group.next()
        }

        if Task.isCancelled {
          group.cancelAll()
          break
        }

        group.addTask { @MainActor @Sendable in
          guard
            let store = try? await self.locator.resolve(placeId: placeId),
            Task.isCancelled == false
          else { return }

          self.resolvedStores[placeId] = store
        }
      }
    }
  }

  func mapItems(for snaps: [Snap]) -> [MapClusterItem] {
    snaps.compactMap { snap in
      let coordinate =
        switch mode {
        case .albums:
          snap.mapCoordinate

        case .stores:
          snap.storePlaceId.flatMap {
            resolvedStores[$0]?.location.coordinate
          }
        }

      return .init(
        snap,
        coordinate: coordinate,
      )
    }
  }

  func placeIds(for snaps: [Snap]) -> Set<String> {
    mode == .stores
      ? Set(snaps.compactMap(\.storePlaceId))
      : []
  }

  func storeLabel(for cluster: MapCluster<MapClusterItem>) -> StoreLabel {
    let placeIds = Set(cluster.members.compactMap(\.snap.storePlaceId))

    if placeIds.count > 1 {
      return .multiple
    }

    if let placeId = placeIds.first, let name = resolvedStores[placeId]?.name {
      return .name(name)
    }

    return .multiple  // TODO(dmoncada): handle corner case.
  }

  func centerOnLatest(items: [MapClusterItem]) {
    guard let coordinate = items.first?.coordinate else {
      return
    }

    let location = CLLocation(
      latitude: coordinate.latitude,
      longitude: coordinate.longitude,
    )

    position = location.position(across: .kilometers(0.5))
  }

  func showAll(items: [MapClusterItem]) {
    guard let first = items.first else {
      return
    }

    var rect = MKMapRect(
      origin: MKMapPoint(first.coordinate),
      size: MKMapSize(width: 0, height: 0),
    )

    for item in items.dropFirst() {
      let point = MKMapPoint(item.coordinate)
      rect = rect.union(
        MKMapRect(
          origin: point,
          size: MKMapSize(
            width: 0,
            height: 0,
          ),
        )
      )
    }

    if rect.width == 0, rect.height == 0 {
      centerOnLatest(items: items)
    } else {
      position = .rect(
        rect.insetBy(
          dx: -rect.width * 0.3,
          dy: -rect.height * 0.3,
        )
      )
    }
  }
}
