import MapKit
import SwiftData
import SwiftUI

struct AlbumMapView: View {
  @Query(sort: \Snap.capturedAt, order: .reverse) private var snaps: [Snap]

  @State private var model = AlbumMapViewModel()
  @State private var position: MapCameraPosition = .automatic

  @State private var selectedSingle: Snap?
  @State private var selectedCluster: AlbumMapPin?

  var body: some View {
    NavigationStack {
      MapReader { proxy in
        let animationEnd = model.nextAnimationEnd

        Map(position: $position) {
          ForEach(model.markers) { marker in
            Annotation(coordinate: marker.pin.coordinate) {
              AlbumAnnotationView(marker: marker) { target in
                switch target {
                case .single(let single): selectedSingle = single
                case .cluster(let cluster): selectedCluster = cluster
                }
              }
            } label: {
              marker.pin.isCluster
                ? Text(.Spatial.clusterMapLabel(count: marker.pin.snaps.count))
                : Text(marker.pin.snaps.first?.album.title ?? "")
            }
            .annotationTitles(
              marker.motion == nil
                ? .automatic
                : .hidden
            )
          }
        }
        .onMapCameraChange(frequency: .continuous) { _ in
          model.updatePins(for: snaps, animated: true, duringCameraMovement: true) {
            proxy.convert($0, to: .local)
          }
        }
        .onMapCameraChange(frequency: .onEnd) { _ in
          model.updatePins(for: snaps, animated: true) {
            proxy.convert($0, to: .local)
          }
        }
        .task(id: animationEnd) {
          guard let animationEnd else { return }
          do {
            try await Task.sleep(until: animationEnd, clock: .continuous)
            model.finishAnimations()
          } catch is CancellationError {
            return
          } catch {
            assertionFailure("Continuous clock failed: \(error)")
          }
        }
        .onAppear {
          centerOnLatest()
          refreshPins(using: proxy)
        }
        .onChange(of: snaps.map(AlbumMapLocationSnapshot.init)) { _, _ in
          refreshPins(using: proxy)
        }
        .overlay {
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
        .toolbar {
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
        .sheet(item: $selectedCluster) { pin in
          AlbumClusterSheet(pin: pin)
        }
        .sheet(item: $selectedSingle) { snap in
          AlbumDetailSheet(snap: snap)
        }
      }
    }
  }

  private func refreshPins(using proxy: MapProxy) {
    model.updatePins(for: snaps) { proxy.convert($0, to: .local) }
  }

  private func centerOnLatest() {
    guard let coordinate = snaps.lazy.compactMap(\.mapCoordinate).first
    else { return }

    position = .region(
      MKCoordinateRegion(
        center: coordinate,
        latitudinalMeters: 2_000,
        longitudinalMeters: 2_000,
      )
    )
  }

  private func showAll() {
    let coordinates = snaps.compactMap(\.mapCoordinate)
    guard let first = coordinates.first else { return }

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

private struct AlbumMapLocationSnapshot: Equatable {
  let id: UUID
  let latitude: Double?
  let longitude: Double?

  init(_ snap: Snap) {
    id = snap.id
    latitude = snap.latitude
    longitude = snap.longitude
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
  let pin: AlbumMapPin

  @State private var selectedSnap: Snap?

  private var resource: LocalizedStringResource {
    .spatialClusterSheetTitle(count: pin.snaps.count)
  }

  var body: some View {
    NavigationStack {
      AlbumClusterView(snaps: pin.snaps) { snap in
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
