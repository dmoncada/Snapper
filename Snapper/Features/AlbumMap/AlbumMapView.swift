import MapKit
import SwiftUI

private typealias Cluster = MapCluster<MapClusterItem>

struct AlbumMapView: View {
  @State private var session = MapClusterSession<MapClusterItem>(
    coordinate: \.coordinate,
    radius: 96,
  )

  @State private var vm = AlbumMapViewModel()

  @State private var selectedSnap: Snap?
  @State private var selectedCluster: Cluster?

  var body: some View {
    NavigationStack {
      DynamicQueryView(vm.descriptor) { snaps in
        Map(position: $vm.position) {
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
        .mapClustering(session, items: snaps.compactMap(MapClusterItem.init))
        .onAppear {
          vm.centerOnLatest(snaps: snaps)
        }
        .overlay {
          EmptyView(snaps: snaps)
        }
        .toolbar {
          ToolbarLeading(vm: vm)
        }
        .toolbar {
          ToolbarTrailing(vm: vm, snaps: snaps)
        }
        .sheet(item: $selectedSnap) { snap in
          AlbumDetailSheet(snap: snap)
        }
        .sheet(item: $selectedCluster) { cluster in
          AlbumClusterSheet(snaps: cluster.members.map(\.snap))
        }
      }
    }
  }
}

private struct EmptyView: View {
  let snaps: [Snap]

  var body: some View {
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
}

private struct ToolbarLeading: ToolbarContent {
  private typealias Mode = AlbumMapViewModel.Mode

  @Bindable var vm: AlbumMapViewModel

  var body: some ToolbarContent {
    ToolbarItem(placement: .topBarLeading) {
      Picker("Mode", selection: $vm.mode) {
        ForEach(Mode.allCases) { mode in
          Label(mode.resource, systemImage: mode.icon)
            .tag(mode)
        }
      }
    }
  }
}

private struct ToolbarTrailing: ToolbarContent {
  let vm: AlbumMapViewModel
  let snaps: [Snap]

  var body: some ToolbarContent {
    let disabled = snaps.allSatisfy { $0.mapCoordinate == nil }

    ToolbarItem(placement: .topBarTrailing) {
      Button(.Spatial.buttonsShowAll, systemImage: "arrow.up.left.and.arrow.down.right") {
        vm.showAll(snaps: snaps)
      }
      .disabled(disabled)
    }

    ToolbarSpacer(.fixed, placement: .topBarTrailing)

    ToolbarItem(placement: .topBarTrailing) {
      Button(.Spatial.buttonsShowLatest, systemImage: "location.fill") {
        vm.centerOnLatest(snaps: snaps)
      }
      .disabled(disabled)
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
