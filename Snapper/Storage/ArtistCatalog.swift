import Foundation
import SwiftData

@MainActor
enum ArtistCatalog {
  static func resolve(
    for dtos: [AlbumArtistDto],
    in context: ModelContext,
  ) throws -> [Artist] {
    try resolve(
      dtos,
      in: context,
      makeId: \.id,
      makeModel: Artist.init(dto:),
    )
  }

  #if DEBUG
  static func resolve(
    for fixtures: [ArtistFixture],
    in context: ModelContext,
  ) throws -> [Artist] {
    try resolve(
      fixtures,
      in: context,
      makeId: \.discogsId,
      makeModel: { $0.makeModel() },
    )
  }
  #endif

  private static func resolve<Entry>(
    _ entries: [Entry],
    in context: ModelContext,
    makeId: (Entry) -> Int?,
    makeModel: (Entry) throws -> Artist,
  ) throws -> [Artist] {
    let ids = Set(entries.compactMap(makeId))

    if ids.isEmpty {
      return []
    }

    let descriptor = FetchDescriptor<Artist>(
      predicate: #Predicate {
        ids.contains($0.discogsId)
      }
    )

    var lookup: [Int: Artist] = [:]

    for artist in try context.fetch(descriptor) where artist.isDeleted == false {
      lookup[artist.discogsId] = artist
    }

    var seen: Set<Int> = []

    return try entries.compactMap { entry in
      guard let id = makeId(entry), seen.insert(id).inserted else {
        return nil
      }
      return try lookup.getValueOrCreate(id) {
        try makeModel(entry)
      }
    }
  }
}
