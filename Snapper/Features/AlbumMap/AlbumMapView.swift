import MapKit
import SwiftData
import SwiftUI

struct AlbumMapView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context

  @Query(sort: \Snap.capturedAt, order: .reverse) private var snaps: [Snap]

  @State private var model = AlbumMapViewModel()
  @State private var position: MapCameraPosition = .automatic

  @State private var selectedSnap: Snap?
  @State private var selectedCluster: AlbumMapPin?

  var body: some View {
    NavigationStack {
      MapReader { proxy in
        Map(position: $position) {
          ForEach(model.pins) { pin in
            Annotation(
              pin.isCluster ? "Albums" : pin.snaps[0].album.title,
              coordinate: pin.coordinate,
              anchor: .bottom,
            ) {
              if pin.isCluster {
                AlbumClusterPin(count: pin.snaps.count) {
                  selectedCluster = pin
                }
              } else if let snap = pin.snaps.first {
                AlbumSinglePin(title: snap.album.title, artist: snap.album.artist?.name) {
                  selectedSnap = snap
                }
              }
            }
            .annotationTitles(.hidden)
          }
        }
        .onMapCameraChange(frequency: .onEnd) { _ in
          refreshPins(using: proxy)
        }
        .onChange(of: snaps.map(AlbumMapLocationSnapshot.init)) { _, _ in
          refreshPins(using: proxy)
        }
        .onAppear {
          centerOnLatest()
          refreshPins(using: proxy)
        }
        .mapControlVisibility(.hidden)
        .overlay {
          if snaps.isEmpty {
            ContentUnavailableView(
              "No albums yet",
              systemImage: "map",
              description: Text("Albums with captured locations will appear here."),
            )
          } else if snaps.allSatisfy({ $0.mapCoordinate == nil }) {
            ContentUnavailableView(
              "No album locations",
              systemImage: "location.slash",
              description: Text("Albums need a captured location to appear on the map."),
            )
          }
        }
        .toolbar {
          let disabled = snaps.allSatisfy { $0.mapCoordinate == nil }

          ToolbarItem(placement: .topBarTrailing) {
            Button("Show All", systemImage: "arrow.up.left.and.arrow.down.right") {
              showAll()
            }
            .disabled(disabled)
          }

          ToolbarSpacer(.fixed, placement: .topBarTrailing)

          ToolbarItem(placement: .topBarTrailing) {
            Button("Latest", systemImage: "location.fill") {
              centerOnLatest()
            }
            .disabled(disabled)
          }
        }
        .sheet(item: $selectedCluster) { pin in
          AlbumClusterSheet(pin: pin)
        }
        .sheet(item: $selectedSnap) { snap in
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
