import Foundation

nonisolated struct AlbumSearchResultDto: Codable, Hashable, Sendable {
  let id: Int
  let title: String
  let artist: String
  let thumbnailUrl: URL?

  let country: String?
  let countryInfo: CountryDto?

  let year: Int?
  let formats: [String]
  let genres: [String]
}
