import Foundation
import SwiftData

@MainActor
struct GenreCatalog {
  private var genresByName: [String: Genre] = [:]

  init(context: ModelContext) throws {
    for genre in try context.fetch(FetchDescriptor<Genre>()) where genre.isDeleted == false {
      let key = Self.trimmedName(genre.name).lowercased()
      genresByName[key] = genre
    }
  }

  static func resolve(
    for names: [String],
    in context: ModelContext,
  ) throws -> [Genre] {
    let names =
      names
      .map(Self.trimmedName)
      .filter { $0.isEmpty == false }

    guard names.isEmpty == false else {
      return []
    }

    var catalog = try Self(context: context)

    return catalog.resolveTrimmedNames(names)
  }

  #if DEBUG
  mutating func resolve(_ names: [String]) -> [Genre] {
    resolveTrimmedNames(
      names
        .map(Self.trimmedName)
        .filter { $0.isEmpty == false }
    )
  }
  #endif

  private mutating func resolveTrimmedNames(_ names: [String]) -> [Genre] {
    var seen: Set<String> = []

    return names.compactMap { name in
      let key = name.lowercased()
      guard seen.insert(key).inserted else {
        return nil
      }
      if let genre = genresByName[key] {
        return genre
      }
      let genre = Genre(name: name)
      genresByName[key] = genre
      return genre
    }
  }

  private static func trimmedName(_ name: String) -> String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
