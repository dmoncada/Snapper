import MapKit
import SwiftData
import SwiftUI

private typealias Cluster = MapCluster<MapClusterItem>

struct AlbumMapView: View {
  @Query(sort: \Snap.capturedAt, order: .reverse) private var snaps: [Snap]

  @State private var session = MapClusterSession<MapClusterItem>(
    coordinate: \.coordinate,
    radius: 96,
  )

  @State private var position: MapCameraPosition = .automatic

  @State private var selectedSnap: Snap?
  @State private var selectedCluster: Cluster?

  var body: some View {
    NavigationStack {
      Map(position: $position) {
        ClusterAnnotations(session) { cluster in
          AnnotationContent(
            cluster: cluster,
            onSingle: { selectedSnap = $0 },
            onCluster: { selectedCluster = $0 },
          )
        } label: { cluster in
          AnnotationLabel(cluster: cluster)
        }
      }
      .withClustering(session, items: snaps.compactMap(MapClusterItem.init))
      .onAppear {
        centerOnLatest()
      }
      .overlay {
        emptyView
      }
      .toolbar {
        toolbarContent
      }
      .sheet(item: $selectedSnap) { snap in
        AlbumDetailSheet(snap: snap)
      }
      .sheet(item: $selectedCluster) { cluster in
        AlbumClusterSheet(snaps: cluster.members.map(\.snap))
      }
    }
  }

  @ViewBuilder
  private var emptyView: some View {
    if snaps.isEmpty {
      ThemeContentUnavailableView.empty(
        .Spatial.stateEmptyAlbumsTitle,
        description: .Spatial.stateEmptyAlbumsDescription,
      )
    } else if snaps.allSatisfy({ $0.mapCoordinate == nil }) {
      ThemeContentUnavailableView.empty(
        .Spatial.stateEmptyLocationsTitle,
        description: .Spatial.stateEmptyLocationsDescription,
      )
    }
  }

  @ViewBuilder
  private var toolbarContent: some ToolbarContent {
    let disabled = snaps.allSatisfy { $0.mapCoordinate == nil }

    ToolbarItem(placement: .topBarTrailing) {
      Button(.Spatial.buttonsShowAll, systemImage: "arrow.up.left.and.arrow.down.right") {
        showAll()
      }
      .disabled(disabled)
    }

    ToolbarSpacer(.fixed, placement: .topBarTrailing)

    ToolbarItem(placement: .topBarTrailing) {
      Button(.Spatial.buttonsShowLatest, systemImage: "location.fill") {
        centerOnLatest()
      }
      .disabled(disabled)
    }
  }

  private func centerOnLatest() {
    guard let location = snaps.lazy.compactMap(\.location).first else {
      return
    }

    position = location.position(across: .kilometers(0.5))
  }

  private func showAll() {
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
          size: MKMapSize(width: 0, height: 0),
        )
      )
    }

    if coordinates.count == 1 {
      centerOnLatest()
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

private struct AnnotationContent: View {
  let cluster: Cluster
  let onSingle: (Snap) -> Void
  let onCluster: (Cluster) -> Void

  var body: some View {
    if let snap = cluster.singleItem?.snap {
      AlbumSingleAnnotation(title: snap.album.title, thumbnailUrl: snap.album.thumbnailUrl) {
        onSingle(snap)
      }
    } else {
      AlbumClusterAnnotation(count: cluster.count) {
        onCluster(cluster)
      }
    }
  }
}

private struct AnnotationLabel: View {
  let cluster: Cluster

  var body: some View {
    if let title = cluster.singleItem?.snap.album.title {
      Text(verbatim: title)
    } else {
      Text(.Spatial.clusterMapLabel(count: cluster.count))
    }
  }
}

extension Snap {
  var mapCoordinate: CLLocationCoordinate2D? {
    guard
      let latitude,
      let longitude,
      latitude.isFinite,
      longitude.isFinite
    else { return nil }

    let coordinate = CLLocationCoordinate2D(
      latitude: latitude,
      longitude: longitude,
    )

    return CLLocationCoordinate2DIsValid(coordinate)
      ? coordinate
      : nil
  }
}

private struct AlbumClusterSheet: View {
  let snaps: [Snap]

  @State private var selectedSnap: Snap?

  private var resource: LocalizedStringResource {
    .spatialClusterSheetTitle(count: snaps.count)
  }

  var body: some View {
    NavigationStack {
      AlbumClusterView(snaps: snaps) { snap in
        selectedSnap = snap
      }
      .sheet(item: $selectedSnap) { snap in
        AlbumDetailSheet(snap: snap)
      }
      .navigationTitle(resource)
      .navigationBarTitleDisplayMode(.inline)
      .withNavigationBarAppearance()
      .withCloseButton()
    }
    .presentationDetents([.large])
    .withSheetBackgroundMaterial()
  }
}

private struct AlbumDetailSheet: View {
  let snap: Snap

  var body: some View {
    NavigationStack {
      AlbumDetailView(snap: snap)
        .presentationDetents([.large])
        .withCloseButton()
    }
  }
}

#if DEBUG
#Preview("Empty", traits: .withoutData) {
  AlbumMapView()
}
#Preview("None", traits: .withHistoryContext(kind: .resetLocations)) {
  AlbumMapView()
}
#Preview("One", traits: .withHistoryContext(kind: .limit(1))) {
  AlbumMapView()
}
#Preview("Few", traits: .withHistoryContext(kind: .limit(4))) {
  AlbumMapView()
}
#Preview("Many", traits: .withHistoryContext(kind: .resetDates(to: .now.subtracting(.days(1))))) {
  AlbumMapView()
}
#endif
