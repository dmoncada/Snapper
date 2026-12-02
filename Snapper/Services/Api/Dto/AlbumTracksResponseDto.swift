import Foundation

nonisolated struct AlbumTracksResponseDto: Codable, Hashable, Sendable {
  let albumUrl: URL?
  let tracks: [AlbumTrackDto]
}
