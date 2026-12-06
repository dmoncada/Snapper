import CoreLocation
import Observation

struct RecordStoreError: LocalizedError {}

@MainActor
@Observable
final class NearbyRecordStoresModel {
  typealias RecordStoreResult = [RecordStoreCandidate]

  private(set) var state:
    LoadingState<
      RecordStoreResult,
      RecordStoreError
    > = .ready

  private(set) var resolvedStore: RecordStoreCandidate?
  private(set) var unavailablePlaceId: String?

  var candidates: [RecordStoreCandidate] {
    state.entity ?? []
  }

  func locate(
    near location: CLLocation,
    using locator: any RecordStoreLocating,
  ) async {
    state = .loading

    do {
      let results = try await locator.locate(
        near: location,
        within: RecordStoreLinkPolicy.searchRadius,
        limit: RecordStoreLinkPolicy.candidateLimit,
      )

      try Task.checkCancellation()

      state = .loaded(results)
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
