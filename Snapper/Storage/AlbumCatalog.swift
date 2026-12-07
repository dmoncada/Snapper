import Foundation
import SwiftData

@MainActor
enum SnapCatalog {
  static func cascadingDelete(
    _ snaps: [Snap],
    in context: ModelContext,
  ) throws {
    if snaps.isEmpty { return }

    try context.transaction {
      let ids = Set(snaps.map(\.persistentModelID))

      let surviving = try context.fetch(
        FetchDescriptor<Snap>(
          predicate: #Predicate<Snap> {
            ids.contains($0.persistentModelID) == false
          }
        )
      )

      var liveAlbumIds = Set<PersistentIdentifier>()
      var liveArtistIds = Set<PersistentIdentifier>()
      var liveGenreIds = Set<PersistentIdentifier>()

      for snap in surviving {
        let album = snap.album

        guard liveAlbumIds.insert(album.persistentModelID).inserted else {
          continue
        }

        liveArtistIds.formUnion(album.artists.map(\.persistentModelID))
        liveGenreIds.formUnion(album.genres.map(\.persistentModelID))
      }

      let unusedAlbums = try context.fetch(
        FetchDescriptor<Album>(
          predicate: #Predicate<Album> {
            liveAlbumIds.contains($0.persistentModelID) == false
          }
        )
      )
      let unusedArtists = try context.fetch(
        FetchDescriptor<Artist>(
          predicate: #Predicate<Artist> {
            liveArtistIds.contains($0.persistentModelID) == false
          }
        )
      )
      let unusedGenres = try context.fetch(
        FetchDescriptor<Genre>(
          predicate: #Predicate<Genre> {
            liveGenreIds.contains($0.persistentModelID) == false
          }
        )
      )

      for snap in snaps {
        context.delete(snap)
      }
      for album in unusedAlbums {
        context.delete(album)
      }
      for artist in unusedArtists {
        context.delete(artist)
      }
      for genre in unusedGenres {
        context.delete(genre)
      }
    }
  }
}
