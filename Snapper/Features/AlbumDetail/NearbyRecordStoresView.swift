import MapKit
import SwiftData
import SwiftUI

struct NearbyRecordStoresView: View {
  @Environment(\.modelContext) private var context
  @Environment(\.recordStoreLocator) private var locator

  let snap: Snap
  let location: CLLocation

  @State private var vm = NearbyRecordStoresModel()
  @State private var searchAttempt = 0
  @State private var alert: AlertDestination?

  var body: some View {
    let linkedId = snap.storePlaceId
    let candidates = vm.candidates

    // place id available:
    // - place id <- "spin cycle" <=> c1
    // - location <- [x.xxx, y.yyy]
    // - candidates <- [c1, c2, c3, ... , c10]

    VStack(alignment: .leading, spacing: Spacing.xs) {
      if linkedId != nil || !candidates.isEmpty {
        HStack(spacing: Spacing.sm) {
          Text(.Detail.sectionsLocationNearby)
            .font(.gillSans(.caption))

          ScrollView(.horizontal) {
            HStack(spacing: Spacing.xs) {
              if let linkedId, !candidates.contains(where: { $0.matches(placeId: linkedId) }) {
                let store = vm.resolvedStore

                RecordStoreToggle(
                  title: store?.name ?? String(localized: .Detail.sectionsLocationLinkedStore),
                  distance: store.map { .meters($0.distance(from: location)) },
                  isUnavailable: vm.unavailablePlaceId == linkedId,
                  isOn: Binding(
                    get: { snap.storePlaceId == linkedId },
                    set: { _ in saveLink(nil) },
                  ),
                )
              }

              ForEach(candidates) { store in
                RecordStoreToggle(
                  title: store.name,
                  distance: .meters(store.distance(from: location)),
                  isUnavailable: vm.unavailablePlaceId.map { store.matches(placeId: $0) } ?? false,
                  isOn: Binding(
                    get: { snap.storePlaceId.map { store.matches(placeId: $0) } ?? false },
                    set: { isOn in saveLink(isOn ? store.placeId : nil) },
                  ),
                )
                .disabled(store.placeId == nil)
              }
            }
            .padding(Padding.sm)
          }
          .scrollIndicators(.hidden)
        }
      }

      switch vm.state {
      case .ready, .loading:
        ProgressView(.Detail.sectionsLocationStateLoading)
          .progressViewStyle(.inline(.trailing))

      case .failed:
        HStack {
          Text(.Detail.sectionsLocationStateFailed)
          Button(.Detail.sectionsLocationRetry) {
            searchAttempt += 1
          }
        }

      case .loaded(let stores) where stores.isEmpty && linkedId == nil:
        Text(.Detail.sectionsLocationStateEmpty)
          .foregroundStyle(.secondary)

      case .loaded:
        EmptyView()
      }
    }
    .font(.gillSans(.caption))
    .controlSize(.small)
    .task(id: searchAttempt) {
      await vm.locate(
        near: location,
        using: locator,
      )
    }
    .task(id: linkedId) {
      await vm.resolve(
        placeId: linkedId,
        using: locator,
      )
    }
    .withAlertDestination($alert)
  }

  private func saveLink(_ placeId: String?) {
    let prevId = snap.storePlaceId
    let pending = snap.autoStoreLookupPending

    snap.storePlaceId = placeId
    snap.autoStoreLookupPending = false

    do {
      try context.save()
    } catch {
      // Revert changes.
      snap.storePlaceId = prevId
      snap.autoStoreLookupPending = pending

      alert = .error(error) {
        saveLink(placeId)
      }
    }
  }
}

#if DEBUG
private struct TestNearbyRecordStoresView: View {
  @Query(sort: \Snap.capturedAt, order: .reverse)
  private var snaps: [Snap]

  var body: some View {
    if let snap = snaps.first, let location = snap.location {
      NearbyRecordStoresView(snap: snap, location: location)
    } else {
      ProgressView()
    }
  }
}

#Preview(traits: .withHistoryContext) {
  TestNearbyRecordStoresView()
}
#endif
