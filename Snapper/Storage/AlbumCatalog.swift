import SwiftData

@MainActor
struct AlbumCatalog {
  static func delete(
    _ albums: [Album],
    in context: ModelContext,
  ) throws {
    stageDeletion(of: albums, in: context)

    try context.save()
  }

  static func stageDeletion(
    of albums: [Album],
    in context: ModelContext,
  ) {
    let deletedIds = Set(albums.map(\.id))
    let artists = Set(albums.flatMap(\.artists))
    let genres = Set(albums.flatMap(\.genres))

    for artist in artists where artist.albums.allSatisfy({ deletedIds.contains($0.id) }) {
      context.delete(artist)
    }

    for genre in genres where genre.albums.allSatisfy({ deletedIds.contains($0.id) }) {
      context.delete(genre)
    }

    for album in albums {
      context.delete(album)
    }
  }
}
