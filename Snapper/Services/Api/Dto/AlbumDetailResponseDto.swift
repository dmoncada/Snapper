import Foundation

nonisolated struct AlbumDetailResponseDto: Codable, Hashable, Sendable {
  let id: Int
  let title: String

  let artists: [AlbumArtistDto]
  let extraArtists: [AlbumArtistDto]

  let discogsUrl: URL?
  let thumbnailUrl: URL?
  let coverImageUrl: URL?

  let year: Int?
  let country: String?
  let countryInfo: CountryDto?

  let formats: [String]
  let labels: [String]
  let genres: [String]
  let barcodes: [String]
}
