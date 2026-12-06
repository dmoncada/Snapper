import Foundation
import Logging

extension AlbumTracksResponseDto {
  static let empty = Self(
    albumUrl: nil,
    tracks: [],
  )
}

extension WikipediaResponseDto {
  static let empty = Self(summary: nil)
}

extension CountryDto {
  static let unitedStates = CountryDto(
    alpha2: "US",
    alpha3: "USA",
    numeric: "840",
    name: "United States",
    officialName: "United States of America",
  )
}

extension Album {
  convenience init(
    dto: AlbumDetailResponseDto
  ) {
    self.init(
      id: UUID(),
      // discogsId: dto.discogsId,
      discogsId: dto.id,
      title: dto.title,

      discogsUrl: dto.discogsUrl,
      thumbnailUrl: dto.thumbnailUrl,
      coverImageUrl: dto.coverImageUrl,

      countryName: dto.countryInfo?.name ?? dto.country,
      countryCode: dto.countryInfo?.alpha2,
      year: dto.year,

      formats: dto.formats.unique(),
      labels: dto.labels.unique(),
      // genres: dto.genres.unique(),
      barcodes: dto.barcodes.unique(),
    )
  }
}

enum ArtistError: Error {
  case noArtist
}

extension Artist {
  convenience init(
    dto: AlbumArtistDto
  ) throws(ArtistError) {
    guard let id = dto.id else {
      Logger.current.warning("Received artist with no ID: \(dto)")
      throw .noArtist
    }

    self.init(
      discogsId: id,
      name: dto.name,
      altName: dto.altName,
      thumbnailUrl: dto.thumbnailUrl,
    )
  }
}

extension Track {
  convenience init(
    dto: AlbumTrackDto,
    album: Album?,
  ) {
    self.init(
      id: UUID(),
      title: dto.title,
      position: dto.position,
      duration: dto.duration,
      previewUrl: dto.previewUrl,
      album: album,
    )
  }
}

extension Summary {
  convenience init(
    dto: WikipediaExtractDto,
    fetchedAt: Date = .now,
  ) {
    self.init(
      url: dto.url,
      title: dto.title,
      extract: dto.extractMarkdown,
      fetchedAt: fetchedAt,
    )
  }
}

extension AlbumSearchResultDto {
  static func fromModel(_ model: Album) -> Self {
    Self(
      id: model.discogsId,
      title: model.title,
      artist: model.artist?.name ?? "",
      thumbnailUrl: model.thumbnailUrl,
      country: "United States",
      countryInfo: .unitedStates,
      year: model.year,
      formats: model.formats,
      genres: model.genres.map(\.name),
    )
  }
}

extension AlbumDetailResponseDto {
  static func fromModel(_ model: Album) -> Self {
    Self(
      id: model.discogsId,
      title: model.title,

      artists: [],
      extraArtists: [],

      discogsUrl: model.discogsUrl,
      thumbnailUrl: model.thumbnailUrl,
      coverImageUrl: model.coverImageUrl,

      year: model.year,

      country: model.countryName,
      countryInfo: model.countryCode.map {
        CountryDto(
          alpha2: $0,
          alpha3: "",
          numeric: "",
          name: model.countryName ?? "",
          officialName: model.countryName ?? "",
        )
      },

      formats: model.formats,
      labels: model.labels,
      genres: model.genres.map(\.name),
      barcodes: model.barcodes,
    )
  }
}

extension AlbumTrackDto {
  static func fromModel(_ model: Track) -> AlbumTrackDto {
    AlbumTrackDto(
      id: model.id.hashValue,
      title: model.title,
      position: model.position,
      duration: model.duration,
      previewUrl: model.previewUrl,
    )
  }
}
