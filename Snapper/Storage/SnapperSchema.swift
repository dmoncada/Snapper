import SwiftData

enum SnapperSchema {
  static var models: [any PersistentModel.Type] {
    [
      Album.self,
      Artist.self,
      Genre.self,
      Snap.self,
      Summary.self,
      Track.self,
    ]
  }
}
