import Foundation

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

  var selectedAt: Date
  var latitude: Double?
  var longitude: Double?
  var isFavorite: Bool

  var tracks: [TrackFixture]

  init(album: Album) {
    id = album.id
    discogsId = album.discogsId

    title = album.title
    artists = album.artists.map(ArtistFixture.init)

    musicUrl = album.musicUrl
    discogsUrl = album.discogsUrl
    thumbnailUrl = album.thumbnailUrl
    coverImageUrl = album.coverImageUrl

    countryName = album.countryName
    countryCode = album.countryCode
    year = album.year

    formats = album.formats.unique()
    labels = album.labels.unique()
    genres = album.genres.map(\.name).unique()
    barcodes = album.barcodes.unique()

    selectedAt = album.selectedAt
    latitude = album.latitude
    longitude = album.longitude
    isFavorite = album.isFavorite

    tracks = album.tracks.map(TrackFixture.init)
  }

  func makeModel() -> Album {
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
      // genres: genres,
      barcodes: barcodes,
      selectedAt: selectedAt,
    )

    album.musicUrl = musicUrl
    album.latitude = latitude
    album.longitude = longitude
    album.isFavorite = isFavorite

    for fixture in tracks {
      let track = fixture.makeModel(album: album)
      album.tracks.append(track)
    }

    return album
  }
}
