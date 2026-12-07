import Foundation
import SwiftData

struct SnapFixture: Codable {
  var id: UUID

  var album: AlbumFixture

  var capturedAt: Date
  var isFavorite: Bool

  var latitude: Double?
  var longitude: Double?
  var storePlaceId: String?
  var locationAccuracy: Double?

  init(_ snap: Snap) {
    id = snap.id

    album = .init(album: snap.album)

    capturedAt = snap.capturedAt
    isFavorite = snap.isFavorite

    latitude = snap.latitude
    longitude = snap.longitude
    storePlaceId = snap.storePlaceId
    locationAccuracy = snap.locationAccuracy
  }

  func makeModel(context: ModelContext) throws -> Snap {
    // TODO(dmoncada): need to resolve albums, not recreate.
    let album = try album.makeModel(context: context)

    let snap = Snap(id: id, album: album)

    snap.capturedAt = capturedAt
    snap.isFavorite = isFavorite

    snap.latitude = latitude
    snap.longitude = longitude
    snap.storePlaceId = storePlaceId
    snap.locationAccuracy = locationAccuracy

    return snap
  }
}

struct AlbumFixture: Codable {
  var id: UUID
  var discogsId: Int

  var title: String
  var artists: [ArtistFixture]

  var musicUrl: URL?
  var discogsUrl: URL?
  var thumbnailUrl: URL?
  var coverImageUrl: URL?

  var countryName: String?
  var countryCode: String?
  var year: Int?

  var formats: [String]
  var labels: [String]
  var genres: [String]
  var barcodes: [String]

  var tracks: [TrackFixture]

  init(album: Album) {
    id = album.id
    discogsId = album.discogsId
    title = album.title

    musicUrl = album.musicUrl
    discogsUrl = album.discogsUrl
    thumbnailUrl = album.thumbnailUrl
    coverImageUrl = album.coverImageUrl

    countryName = album.countryName
    countryCode = album.countryCode
    year = album.year

    formats = album.formats.unique()
    labels = album.labels.unique()
    barcodes = album.barcodes.unique()

    artists = album.artists.map(ArtistFixture.init)
    genres = album.genres.map(\.name).unique()
    tracks = album.tracks.map(TrackFixture.init)
  }

  func makeModel(context: ModelContext) throws -> Album {
    let album = Album(
      id: id,
      discogsId: discogsId,
      title: title,

      discogsUrl: discogsUrl,
      thumbnailUrl: thumbnailUrl,
      coverImageUrl: coverImageUrl,

      countryName: countryName,
      countryCode: countryCode,
      year: year,

      formats: formats,
      labels: labels,
      barcodes: barcodes,
    )

    let artists = try ArtistCatalog.resolve(for: artists, in: context)
    let genres = try GenreCatalog.resolve(for: genres, in: context)
    let tracks = tracks.map { $0.makeModel(album: album) }

    album.artist = artists.first
    album.artists.append(contentsOf: artists)
    album.genres.append(contentsOf: genres)
    album.tracks.append(contentsOf: tracks)
    album.musicUrl = musicUrl

    return album
  }
}
