import Foundation
import SwiftData

@MainActor
struct ArtistCatalog {
  private var artistsById: [Int: Artist] = [:]

  init(context: ModelContext, ids: [Int]) throws {
    guard ids.isEmpty == false else {
      return
    }

    let descriptor = FetchDescriptor<Artist>(
      predicate: #Predicate { ids.contains($0.discogsId) }
    )

    for artist in try context.fetch(descriptor) where artist.isDeleted == false {
      artistsById[artist.discogsId] = artist
    }
  }

  static func resolve(
    for dtos: [AlbumArtistDto],
    in context: ModelContext,
  ) throws -> [Artist] {
    var catalog = try Self(
      context: context,
      ids: dtos.compactMap(\.id),
    )

    return catalog.resolve(
      dtos,
      id: \.id,
      makeModel: Artist.init(dto:),
    )
  }

  #if DEBUG
  mutating func resolve(
    _ fixtures: [ArtistFixture]
  ) -> [Artist] {
    resolve(
      fixtures,
      id: { $0.discogsId },
      makeModel: { $0.makeModel() },
    )
  }
  #endif

  private mutating func resolve<Entry>(
    _ entries: [Entry],
    id: (Entry) -> Int?,
    makeModel: (Entry) -> Artist?,
  ) -> [Artist] {
    var seen: Set<Int> = []

    return entries.compactMap { entry in
      guard let id = id(entry), seen.insert(id).inserted else {
        return nil
      }
      if let artist = artistsById[id] {
        return artist
      }
      let artist = makeModel(entry)
      artistsById[id] = artist
      return artist
    }
  }
}
