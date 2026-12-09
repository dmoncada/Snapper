import Foundation

enum LoadingState<Entity, Failure: LocalizedError> {
  case ready
  case loading
  case loaded(Entity)
  case failed(Failure)
}

extension LoadingState {
  var isLoading: Bool {
    if case .loading = self {
      return true
    }
    return false
  }

  var isFailed: Bool {
    if case .failed = self {
      return true
    }
    return false
  }

  var entity: Entity? {
    if case .loaded(let entity) = self {
      return entity
    }
    return nil
  }
}
