import Foundation
import SwiftData

protocol ApiClient {
  func health() async throws

  func searchAlbums(
    term: String?,
    barcode: String?,
    limit: Int,
  ) async throws -> [AlbumSearchResultDto]

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto
  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto
  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto
  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto
}

struct NullApiClient: ApiClient {
  private let error = URLError(.resourceUnavailable)

  func health() async throws {}

  func searchAlbums(
    term: String?,
    barcode: String?,
    limit: Int,
  ) async throws -> [AlbumSearchResultDto] {
    []
  }

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto {
    throw error
  }

  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto {
    .empty
  }

  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto {
    .empty
  }

  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto {
    .empty
  }
}

struct SlowApiClient: ApiClient {
  private let error = URLError(.resourceUnavailable)

  func health() async throws {
    await sleepIndefinitely()
  }

  func searchAlbums(
    term: String?,
    barcode: String?,
    limit: Int,
  ) async throws -> [AlbumSearchResultDto] {
    await sleepIndefinitely()
    return []
  }

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto {
    await sleepIndefinitely()
    throw error
  }

  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto {
    await sleepIndefinitely()
    return .empty
  }

  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto {
    await sleepIndefinitely()
    return .empty
  }

  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto {
    await sleepIndefinitely()
    return .empty
  }

  private func sleepIndefinitely() async {
    try? await Task.sleep(for: .seconds(9999))
  }
}

struct FailApiClient: ApiClient {
  private let error = URLError(.resourceUnavailable)

  func health() async throws {
    throw error
  }

  func searchAlbums(
    term: String?,
    barcode: String?,
    limit: Int,
  ) async throws -> [AlbumSearchResultDto] {
    throw error
  }

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto {
    throw error
  }

  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto {
    throw error
  }

  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto {
    throw error
  }

  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto {
    throw error
  }
}

struct StubApiClient: ApiClient {
  init(_ container: ModelContainer, count: Int = 10) {
    self.container = container
    self.count = max(0, count)
  }

  private let container: ModelContainer
  private let count: Int

  private var albums: [Album] {
    let sortBy = SortDescriptor(\Album.selectedAt, order: .reverse)
    let fetch = FetchDescriptor(sortBy: [sortBy])
    let albums = try? container.mainContext.fetch(fetch)
    return albums ?? []
  }

  func health() async throws {}

  func searchAlbums(
    term: String?,
    barcode: String?,
    limit: Int,
  ) async throws -> [AlbumSearchResultDto] {
    throw URLError(.resourceUnavailable)
  }

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto {
    guard let album = albums.first(where: { $0.discogsId == id }) else {
      throw URLError(.resourceUnavailable)
    }

    return AlbumDetailResponseDto.fromModel(album)
  }

  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto {
    guard let album = albums.first(where: { $0.discogsId == id }) else {
      throw URLError(.resourceUnavailable)
    }

    let tracks = album.tracks.map { AlbumTrackDto.fromModel($0) }

    return .init(
      albumUrl: album.musicUrl,
      tracks: tracks,
    )
  }

  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto {
    .empty
  }

  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto {
    .empty
  }
}

extension ApiClient where Self == NullApiClient {
  static var null: Self {
    Self()
  }
}

extension ApiClient where Self == SlowApiClient {
  static var slow: Self {
    Self()
  }
}

extension ApiClient where Self == FailApiClient {
  static var fail: Self {
    Self()
  }
}

extension ApiClient where Self == StubApiClient {
  static func stub(_ container: ModelContainer, count: Int = 10) -> Self {
    Self(container, count: count)
  }
}
