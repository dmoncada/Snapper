import MapKit
import SwiftUI

struct AlbumLocationSection: View {
  let snap: Snap

  @State private var isPresented = false

  var body: some View {
    Group {
      if snap.hasStore || snap.hasLocation {
        LocationSection(snap: snap)
      } else {
        SelectionButton {
          isPresented = true
        }
      }
    }
    .sheet(isPresented: $isPresented) {
      // LocationPicker(hasLocation: snap.hasLocation) { store in
      //   snap.storePlaceId = store?.identifier?.rawValue
      // }
    }
  }

  private struct SelectionButton: View {
    let action: () -> Void

    var body: some View {
      Button(action: action) {
        Text(.Detail.sectionsLocationButtonsAdd)
          .padding(.vertical, 8)
          .frame(maxWidth: .infinity)
          .font(Typography.Content.md)
          .foregroundStyle(.themePrimaryActive)
          .background(.themeSurface1, in: .rect(cornerRadius: 4))
          .contentShape(.rect)
      }
      .buttonStyle(.plain)
    }
  }
}

private struct LocationSection: View {
  @Environment(\.recordStoreLocator) private var locator

  let snap: Snap

  @State private var cameraPosition: MapCameraPosition = .automatic
  @State private var locationName: String?
  @State private var store: MKMapItem?
  @State private var isExpanded = true

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.sm) {
      DisclosureGroup(isExpanded: $isExpanded) {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom]) {
          Marker(snap.album.title, systemImage: "music.note", coordinate: coordinate)
            .tint(.accent)
        }
        .mapStyle(
          .standard(
            pointsOfInterest: .including([.store]),
            showsTraffic: false,
          )
        )
        .frame(height: 200)
        .overlay(alignment: .bottomTrailing) {
          RecenterButton(action: recenter)
            .padding(Padding.lg)
        }
      } label: {
        Header(title: title, subtitle: subtitle)
      }
      .disclosureGroupStyle(.theme(.surface1))

      RecordStoreSelectionView(snap: snap)
    }
    .task(id: snap.id) {
      await updateName()
    }
    .task(id: snap.storePlaceId) {
      await updateStore()
    }
    .onChange(of: store) {
      recenter()
    }
    .onChange(of: isExpanded, initial: true) {
      recenter()
    }
  }

  private struct Header: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource

    var body: some View {
      VStack(alignment: .leading, spacing: 0) {
        Text(title)
          .font(Typography.Section.header.level1)

        Text(subtitle)
          .font(Typography.Section.header.level2)
      }
      .lineLimit(1)
    }
  }

  private struct RecenterButton: View {
    let action: () -> Void

    var body: some View {
      Button(
        .Detail.sectionsLocationButtonsRecenter,
        systemImage: "location.fill",
        action: action,
      )
      .buttonStyle(.glass(appearance: .highlighted, in: .circle))
      .labelStyle(.iconOnly)
    }
  }

  private var title: LocalizedStringResource {
    if let name = store?.name {
      return .string(name)
    }

    return .Detail.sectionsLocationHeader
  }

  private var subtitle: LocalizedStringResource {
    if let address = store?.address?.shortAddress {
      return .string(address)
    }

    if let locationName {
      return .Detail.sectionsLocationCaption(locationName: locationName)
    }

    return .string("")  // TODO(dmoncada): return more meaningful result.
  }

  private var effectiveLocation: CLLocation {
    store?.location ?? snap.location ?? .newYork  // TODO(dmoncada): add real fallback.
  }

  private var coordinate: CLLocationCoordinate2D {
    effectiveLocation.coordinate
  }

  private func updateName() async {
    if let location = snap.location {
      locationName = try? await location.shortName
    }
  }

  private func updateStore() async {
    if let placeId = snap.storePlaceId {
      store = try? await locator.resolve(placeId: placeId)
    } else {
      store = nil
    }
  }

  private func center(at location: CLLocation) {
    cameraPosition = location.position(across: .kilometers(1))
  }

  private func recenter() {
    withAnimation {
      center(at: effectiveLocation)
    }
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
      AlbumLocationSection(snap: snap)
    } else {
      ProgressView()
    }
  }
}

#Preview(traits: .withHistoryContext) {
  let location: CLLocation = .newYork

  TestAlbumLocationSection(location: location)
    .padding()
}
#endif
