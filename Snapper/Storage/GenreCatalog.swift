import Foundation
import SwiftData

@MainActor
enum GenreCatalog {
  static func resolve(
    for names: [String],
    in context: ModelContext,
  ) throws -> [Genre] {
    let names = names.map(trimmed).filter { $0.isEmpty == false }

    if names.isEmpty {
      return []
    }

    var lookup: [String: Genre] = [:]

    for genre in try context.fetch(FetchDescriptor<Genre>()) where genre.isDeleted == false {
      lookup[makeKey(for: genre.name)] = genre
    }

    var seen: Set<String> = []

    return names.compactMap { name in
      let key = makeKey(for: name)
      guard seen.insert(key).inserted else {
        return nil
      }
      return lookup.getValueOrCreate(key) {
        Genre(name: name)
      }
    }
  }

  private static func makeKey(for name: String) -> String {
    trimmed(name).lowercased()
  }

  private static func trimmed(_ name: String) -> String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
