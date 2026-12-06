extension Dictionary {
  mutating func getValueOrCreate(
    _ key: Key,
    create: () throws -> Value,
  ) rethrows -> Value {
    if let value = self[key] {
      return value
    }

    let value = try create()
    self[key] = value
    return value
  }
}
