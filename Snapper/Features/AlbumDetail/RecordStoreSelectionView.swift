import MapKit
import SwiftUI

struct RecordStoreSelectionView: View {
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.recordStoreLocator) private var locator

  @State private var model = RecordStoreSelectionModel()
  @State private var isPresented = false

  @Bindable var snap: Snap

  var body: some View {
    HStack {
      if size < .accessibility1, let location = snap.location {
        switch model.state {
        case .loading:
          LoadingProgress()

        case .loaded(let suggestions):
          SuggestionsCaption()
          SuggestionsScrollView(
            snap: snap,
            location: location,
            suggestions: suggestions,
          )

        case .loaded(let suggestions) where suggestions.isEmpty:
          EmptyView()

        default:
          EmptyView()
        }
      }

      Spacer()

      Button(.Detail.sectionsLocationButtonsPick, systemImage: "storefront") {
        isPresented = true
      }
      .labelStyle(.badge(appearance: .highlighted))
      .buttonStyle(.plain)
    }
    .controlSize(.small)
    .imageScale(.small)
    .task {
      await locate()
    }
    .sheet(isPresented: $isPresented) {
      // LocationPicker(hasLocation: snap.hasLocation) { store in
      //  snap.storePlaceId = store?.identifier?.rawValue
      // }
    }
  }

  private func locate() async {
    if let location = snap.location {
      await model.locate(
        near: location,
        using: locator,
      )
    }
  }
}

private struct LoadingProgress: View {
  var body: some View {
    ProgressView(.Detail.sectionsLocationStateLoading)
      .progressViewStyle(.inline(.trailing))
      .font(Typography.Content.caption)
      .foregroundStyle(.themePrimary)
  }
}

private struct SuggestionsCaption: View {
  var body: some View {
    Text(.Detail.sectionsLocationNearby)
      .font(Typography.Content.caption)
      .foregroundStyle(.themePrimary)
  }
}

private struct SuggestionsScrollView: View {
  @Bindable var snap: Snap
  let location: CLLocation
  let suggestions: [MKMapItem]

  var body: some View {
    ScrollView(.horizontal) {
      HStack {
        ForEach(suggestions, id: \.stableId) { suggestion in
          if let id = suggestion.identifier?.rawValue, let name = suggestion.name {
            let distance = suggestion.location.distance(from: location)

            RecordStoreToggle(
              title: .string(name),
              distance: .meters(distance),
              isOn: $snap[isSelected: id],
            )
          }
        }
      }
      .padding(LineWidth.hairline)
    }
    .scrollIndicators(.hidden, axes: .horizontal)
  }
}

extension Snap {
  fileprivate subscript(isSelected placeId: String) -> Bool {
    get { storePlaceId == placeId }
    set {
      if newValue {
        storePlaceId = placeId
      } else if storePlaceId == placeId {
        storePlaceId = nil
      }
    }
  }
}
