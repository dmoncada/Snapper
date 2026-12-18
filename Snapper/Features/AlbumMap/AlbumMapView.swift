import MapKit
import SwiftUI

private typealias Cluster = MapCluster<MapClusterItem>

struct AlbumMapView: View {
  @AppStorage(.storageKeys.mapMode)
  private var storedMode: AlbumSpatialViewModel.Mode = .albums

  @Environment(\.recordStoreLocator) private var storeLocator

  @Environment(AlbumSpatialViewModel.self) private var vm

  @State private var session = MapClusterSession<MapClusterItem>(radius: 96)

  var body: some View {
    NavigationStack {
      DynamicQueryView(vm.descriptor) { snaps in
        @Bindable var vm = vm
        let items = vm.mapItems(for: snaps)
        let placeIds = vm.placeIds(for: snaps)

        Map(position: $vm.position) {
          ClusterAnnotations(session) { cluster in
            AnnotationContent(cluster: cluster, vm: vm)
          } label: { cluster in
            AnnotationLabel(cluster: cluster, vm: vm)
          }
        }
        .mapClustering(session, items: items)
        .task(id: placeIds) {
          await vm.resolveStores(for: placeIds)
        }
        .onAppear {
          vm.centerOnLatest(items: items)
        }
        .overlay {
          EmptyState(state: vm.emptyState)
        }
        .toolbar {
          ModePicker(vm: vm)
        }
        .toolbar {
          MapControls(vm: vm, items: items)
        }
        .sheet(item: $vm.selectedSnap) { snap in
          AlbumDetailSheet(snap: snap)
        }
        .sheet(item: $vm.selectedCluster) { cluster in
          AlbumClusterSheet(snaps: cluster.members.map(\.snap))
        }
      }
    }
    .onChange(of: storedMode, initial: true) {
      vm.mode = storedMode
    }
    .onChange(of: vm.mode) {
      storedMode = vm.mode
    }
  }
}

private struct EmptyState: View {
  let state: AlbumSpatialViewModel.EmptyState?

  var body: some View {
    switch state {
    case .noAlbums:
      ThemeContentUnavailableView.empty(
        .Spatial.stateEmptyAlbumsTitle,
        description: .Spatial.stateEmptyAlbumsDescription,
      )

    case .noStores:
      ThemeContentUnavailableView.empty(
        .Spatial.stateEmptyLocationsTitle,
        description: .Spatial.stateEmptyLocationsDescription,
      )

    default:
      EmptyView()
    }
  }
}

private struct ModePicker: ToolbarContent {
  @Bindable var vm: AlbumSpatialViewModel

  private let placement: ToolbarItemPlacement

  init(
    vm: AlbumSpatialViewModel,
    placement: ToolbarItemPlacement = .topBarLeading,
  ) {
    self.vm = vm
    self.placement = placement
  }

  private var isStore: Binding<Bool> {
    Binding(
      get: { vm.mode == .stores },
      set: { vm.mode = $0 ? .stores : .albums },
    )
  }

  var body: some ToolbarContent {
    ToolbarItem(placement: placement) {
      Toggle("Mode", systemImage: "storefront", isOn: isStore)
    }
  }
}

private struct MapControls: ToolbarContent {
  let vm: AlbumSpatialViewModel
  let items: [MapClusterItem]

  private let placement: ToolbarItemPlacement

  init(
    vm: AlbumSpatialViewModel,
    items: [MapClusterItem],
    placement: ToolbarItemPlacement = .topBarTrailing,
  ) {
    self.vm = vm
    self.items = items
    self.placement = placement
  }

  var body: some ToolbarContent {
    ToolbarItemGroup(placement: placement) {
      Button(.Spatial.buttonsShowAll, systemImage: "arrow.up.left.and.arrow.down.right") {
        vm.showAll(items: items)
      }
      .disabled(items.isEmpty)

      Button(.Spatial.buttonsShowLatest, systemImage: "location.fill") {
        vm.centerOnLatest(items: items)
      }
      .disabled(items.isEmpty)
    }
  }
}

private struct AnnotationContent: View {
  let cluster: Cluster
  let vm: AlbumSpatialViewModel

  var body: some View {
    if vm.mode == .albums, let snap = cluster.singleItem?.snap {
      AlbumSingleAnnotation(title: snap.album.title, thumbnailUrl: snap.album.thumbnailUrl) {
        vm.selectedSnap = snap
      }
    } else {
      AlbumClusterAnnotation(count: cluster.count) {
        vm.selectedCluster = cluster
      }
    }
  }
}

private struct AnnotationLabel: View {
  let cluster: Cluster
  let vm: AlbumSpatialViewModel

  var body: some View {
    let label = vm.storeLabel(for: cluster)

    if vm.mode == .albums {
      if let title = cluster.singleItem?.snap.album.title {
        Text(verbatim: title)
      } else {
        Text(.Spatial.clusterLabelMultipleAlbums)
      }
    } else {
      if case .name(let name) = label {
        Text(verbatim: name)
      } else {
        Text(.Spatial.clusterLabelMultipleStores)
      }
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

    return coordinate.isValid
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
#Preview("Empty", traits: .withHistoryContext(kind: .empty)) {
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
