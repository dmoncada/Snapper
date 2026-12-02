import Foundation

nonisolated struct AlbumArtistDto: Codable, Hashable, Sendable {
  let id: Int?
  let name: String
  let altName: String?
  let thumbnailUrl: URL?
}
