import Foundation
import SwiftData

extension ModelContainer {
  func getSchemaAsJson() throws -> String {
    let models: [[String: Any]] = schema.entities.map { entity in
      let properties: [[String: String]] = entity.properties.map { property in
        [
          "name": property.name,
          "metadataType": String(describing: type(of: property)),
          "metadata": String(describing: property),
        ]
      }

      return [
        "name": entity.name,
        "properties": properties,
      ]
    }

    let json: [String: Any] = [
      "models": models
    ]

    let data = try JSONSerialization.data(
      withJSONObject: json,
      options: [
        .fragmentsAllowed,
        .prettyPrinted,
        .sortedKeys,
      ],
    )

    return String(decoding: data, as: UTF8.self)
  }

  func getModelCountAsJson<T: PersistentModel>(of type: T.Type) throws -> String {
    let context = ModelContext(self)

    let count = try context.fetchCount(FetchDescriptor<T>())

    let json: [String: Any] = [
      "model": String(describing: type),
      "count": count,
    ]

    let data = try JSONSerialization.data(
      withJSONObject: json,
      options: [
        .prettyPrinted,
        .sortedKeys,
      ],
    )

    return String(decoding: data, as: UTF8.self)
  }
}

extension ModelContext {
  func fetchAll<T: PersistentModel>(_ type: T.Type = T.self) -> [T] {
    let models = try? fetch(FetchDescriptor<T>())
    return models ?? []
  }

  func fetchAll<T: PersistentModel>(
    where predicate: Predicate<T>
  ) -> [T] {
    let descriptor = FetchDescriptor<T>(predicate: predicate)
    let results = try? fetch(descriptor)
    return results ?? []
  }

  func fetchSingle<T: PersistentModel>(
    where predicate: Predicate<T>
  ) -> T? {
    var descriptor = FetchDescriptor<T>(predicate: predicate)
    descriptor.fetchLimit = 1
    return try? fetch(descriptor).first
  }

  func getCount<T: PersistentModel>(for type: T.Type) -> Int {
    let count = try? self.fetchCount(FetchDescriptor<T>())
    return count ?? -1
  }

  func getCount<T: PersistentModel>(using descriptor: FetchDescriptor<T>) -> Int {
    let count = try? self.fetchCount(descriptor)
    return count ?? -1
  }

  var sqliteLocation: String? {
    container.configurations.first?.url.path(percentEncoded: false)
  }
}
