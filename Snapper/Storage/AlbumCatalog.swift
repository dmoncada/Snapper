import Foundation
import SwiftData

@MainActor
enum SnapCatalog {
  static func cascadingDelete(
    _ snaps: [Snap],
    in context: ModelContext,
  ) throws {
    try context.transaction {
      var pending: [Int: Album] = [:]

      // Delete snaps.
      for snap in snaps {
        let album = snap.album
        context.delete(snap)

        if album.snaps.isEmpty {
          pending[album.discogsId] = album
        }
      }

      // Delete albums.
      for album in pending.values {
        context.delete(album)
      }

      // Delete artists.
      try context.delete(
        model: Artist.self,
        where: #Predicate { artist in
          artist.albums.isEmpty
        },
      )

      // Delete genres.
      try context.delete(
        model: Genre.self,
        where: #Predicate { genre in
          genre.albums.isEmpty
        },
      )
    }
  }
}
