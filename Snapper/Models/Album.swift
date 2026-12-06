import Foundation
import SwiftData

@Model
final class Album: Identifiable {
  @Attribute(.unique)
  var id: UUID
  var discogsId: Int

  var title: String

  @Relationship(
    deleteRule: .nullify,
    inverse: \Artist.albums,
  )
  var artists: [Artist] = []

  var musicUrl: URL?
  var discogsUrl: URL?
  var thumbnailUrl: URL?
  var coverImageUrl: URL?

  var countryName: String?
  var countryCode: String?
  var year: Int?

  var formats: [String]
  var labels: [String]

  @Relationship(
    deleteRule: .nullify,
    inverse: \Genre.albums,
  )
  var genres: [Genre] = []

  var barcodes: [String]

  @Relationship(
    // deleteRule: .cascade,
    inverse: \Snap.album
  )
  var snaps: [Snap] = []

  @Relationship(
    deleteRule: .cascade,
    inverse: \Track.album,
  )
  var tracks: [Track] = []

  @Relationship(deleteRule: .cascade)
  var summary: Summary?

  init(
    id: UUID = UUID(),
    discogsId: Int,
    title: String,
    discogsUrl: URL?,
    thumbnailUrl: URL?,
    coverImageUrl: URL?,
    countryName: String?,
    countryCode: String?,
    year: Int?,
    formats: [String],
    labels: [String],
    barcodes: [String],
  ) {
    self.id = id
    self.discogsId = discogsId
    self.title = title
    self.discogsUrl = discogsUrl
    self.thumbnailUrl = thumbnailUrl
    self.coverImageUrl = coverImageUrl
    self.countryName = countryName
    self.countryCode = countryCode
    self.year = year
    self.formats = formats
    self.labels = labels
    self.barcodes = barcodes
  }
}

extension Album {
  var artist: Artist? {
    artists.first
  }
}
