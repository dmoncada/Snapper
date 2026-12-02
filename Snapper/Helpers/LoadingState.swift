import Foundation

enum LoadingState<Entity, Failure: LocalizedError> {
  case ready
  case loading
  case loaded(Entity)
  case failed(Failure)
}

extension LoadingState {
  var isLoaded: Bool {
    if case .loaded = self {
      return true
    }
    return false
  }
}

extension LoadingState {
  var entity: Entity? {
    guard case .loaded(let entity) = self else {
      return nil
    }
    return entity
  }
}
