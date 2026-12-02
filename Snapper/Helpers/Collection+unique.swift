nonisolated extension Collection where Element == String {
  func unique() -> [String] {
    var seen = Set<String>()
    return filter { seen.insert($0).inserted }
  }
}
