import Foundation
import SwiftData

@Model
final class Snap: Identifiable {
  @Attribute(.unique)
  var id: UUID

  var album: Album

  var capturedAt: Date
  var isFavorite = false

  var latitude: Double?
  var longitude: Double?
  var locationAccuracy: Double?
  var locationStatusRaw = AlbumLocationStatus.pending.rawValue

  var storePlaceId: String?
  var autoStoreLookupPending: Bool

  init(
    id: UUID = UUID(),
    album: Album,
    capturedAt: Date = .now,
    autoLinkStore: Bool = false,
  ) {
    self.id = id
    self.album = album
    self.capturedAt = capturedAt
    self.autoStoreLookupPending = autoLinkStore
  }
}
