import MapKit
import SwiftUI

struct AlbumLocationSection: View {
  let snap: Snap
  let location: CLLocation

  @State private var cameraPosition: MapCameraPosition = .automatic
  @State private var locationName: String?
  @State private var isExpanded = true

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      DisclosureGroup(isExpanded: $isExpanded) {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
          Marker(coordinate: location.coordinate) {
            Text(verbatim: snap.album.title)
          }
          .tint(.accent)
        }
        .frame(height: 200)
        .overlay(alignment: .bottomTrailing) {
          VStack {
            Button(.Detail.sectionsLocationButtonsRecenter, systemImage: "location.fill") {
              withAnimation(.easeInOut(duration: 0.375)) {
                recenter()
              }
            }
            .padding(Padding.md)
            .labelStyle(.iconOnly)
            .foregroundStyle(.themePrimaryActive)
            .glassEffect(.clear.tint(.themeSurface1))
          }
          .padding(Padding.lg)
        }
      } label: {
        VStack(alignment: .leading, spacing: 0) {
          Text(.Detail.sectionsLocationHeader)
            .font(Typography.Section.header.level1)

          if let locationName {
            Text(.Detail.sectionsLocationCaption(locationName: locationName))
              .font(Typography.Section.header.level2)
          }
        }
      }
      .disclosureGroupStyle(.theme(.surface1))

      // NearbyRecordStoresView(snap: snap, location: location)
    }
    .onChange(of: isExpanded, initial: true) { _, newValue in
      if newValue {
        recenter()
      }
    }
    .task(id: snap.id) {
      if locationName == nil {
        locationName = try? await location.shortName
      }
    }
  }

  private func recenter() {
    cameraPosition = location.position(across: .meters(1000))
  }
}

#if DEBUG
import Logging
import SwiftData

private struct TestAlbumLocationSection: View {
  @Query(sort: \Snap.capturedAt, order: .reverse)
  private var snaps: [Snap]

  let location: CLLocation

  var body: some View {
    if let snap = snaps.first {
      AlbumLocationSection(snap: snap, location: location)
    } else {
      ProgressView()
    }
  }
}

#Preview("Fail", traits: .withHistoryContext) {
  let location: CLLocation = .newYork

  TestAlbumLocationSection(location: location)
    .padding()
}

#Preview("Live", traits: .withHistoryContext) {
  let location: CLLocation = .newYork

  TestAlbumLocationSection(location: location)
    .padding()
}
#endif
