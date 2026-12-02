nonisolated struct CountryDto: Codable, Hashable, Sendable {
  let alpha2: String
  let alpha3: String
  let numeric: String
  let name: String
  let officialName: String?
}
