import CoreLocation
import MapKit
import Observation

struct RecordStoreError: LocalizedError {}

@MainActor
@Observable
final class RecordStoreSelectionModel {
  typealias RecordStoreResult = (
    id: UUID,
    suggestions: [MKMapItem]
  )

  private(set) var state:
    LoadingState<
      RecordStoreResult,
      RecordStoreError
    > = .ready

  private(set) var resolvedStore: MKMapItem?
  private(set) var unavailablePlaceId: String?

  func locate(
    id: UUID,
    near location: CLLocation,
    using locator: any RecordStoreLocating,
  ) async {
    if case .loaded(let result) = state, result.id == id {
      return
    }

    state = .loading

    do {
      let results = try await locator.locate(
        near: location,
        within: RecordStoreLinkPolicy.searchRadius,
        limit: RecordStoreLinkPolicy.candidateLimit,
      )

      try Task.checkCancellation()

      state = .loaded((id, results))
    } catch is CancellationError {
      // No-op.
    } catch {
      if Task.isCancelled { return }
      state = .failed(.init())
    }
  }

  func resolve(
    placeId: String?,
    using locator: any RecordStoreLocating,
  ) async {
    resolvedStore = nil
    unavailablePlaceId = nil

    guard let placeId else { return }

    do {
      let store = try await locator.resolve(placeId: placeId)
      try Task.checkCancellation()

      resolvedStore = store
      if resolvedStore == nil {
        unavailablePlaceId = placeId
      }
    } catch {
      // A failed request does not establish whether the listing still exists.
    }
  }
}
