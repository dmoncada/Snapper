import Foundation
import SwiftData

@MainActor
enum SampleDataStore {
  static func makeContainer(
    named name: String = "albums",
    limit: Int = 10,
  ) throws -> ModelContainer {
    let configuration = ModelConfiguration(
      isStoredInMemoryOnly: true
    )

    let container = try ModelContainer(
      for: SnapperStore.schema,
      configurations: [configuration],
    )

    if limit <= 0 {
      return container
    }

    var file = try SampleDataLoader.importData(named: name)

    file.snaps = Array(
      file
        .snaps
        .sorted { $0.capturedAt > $1.capturedAt }
        .prefix(min(limit, 10))
    )

    try SampleDataLoader.insert(
      file,
      into: container.mainContext,
    )

    return container
  }

  static func makeEmpty() throws -> ModelContainer {
    try makeContainer(limit: 0)
  }
}
