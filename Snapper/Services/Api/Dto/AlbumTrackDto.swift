import Foundation

nonisolated struct AlbumTrackDto: Codable, Hashable, Sendable {
  let id: Int?
  let title: String
  let position: String
  /// Duration in milliseconds.
  let duration: Int?
  let previewUrl: URL?
}
