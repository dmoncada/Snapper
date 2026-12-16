import MapKit
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AlbumMapViewModel {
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

  var mode: Mode = .albums
  var position: MapCameraPosition = .automatic

  var descriptor: FetchDescriptor<Snap> {
    let predicate: Predicate<Snap>

    switch mode {
    case .albums:
      predicate = #Predicate { _ in true }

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

  func centerOnLatest(snaps: [Snap]) {
    guard let location = snaps.lazy.compactMap(\.location).first else {
      return
    }

    position = location.position(across: .kilometers(0.5))
  }

  func showAll(snaps: [Snap]) {
    let coordinates = snaps.compactMap(\.mapCoordinate)

    guard let first = coordinates.first else {
      return
    }

    var rect = MKMapRect(
      origin: MKMapPoint(first),
      size: MKMapSize(width: 0, height: 0),
    )

    for coordinate in coordinates.dropFirst() {
      let point = MKMapPoint(coordinate)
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

    if coordinates.count == 1 {
      centerOnLatest(snaps: snaps)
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
