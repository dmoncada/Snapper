import Logging
import SwiftUI

@MainActor
@Observable
final class AlbumDetailViewModel {
  typealias TracksResult = [Track]
  typealias SummaryResult = (
    Summary?,
    Summary?
  )

  init(
    logger: Logger = .current,
    apiClient: any ApiClient = .null,
  ) {
    self.logger = logger
    self.apiClient = apiClient
  }

  private(set) var tracksState:
    LoadingState<
      TracksResult,
      TracksError
    > = .ready

  private(set) var summaryState:
    LoadingState<
      SummaryResult,
      SummaryError,
    > = .ready

  private let logger: Logger
  private let apiClient: ApiClient

  func fetchTracks(for album: Album) async {
    guard album.tracks.isEmpty else {
      tracksState = .loaded(album.tracks.positionSorted)
      return
    }

    tracksState = .loading

    do {
      let response = try await apiClient.fetchAlbumTracks(id: album.discogsId)
      try Task.checkCancellation()

      album.musicUrl = response.albumUrl
      album.tracks.append(contentsOf: response.tracks.map { Track(dto: $0, album: album) })
      logger.debug("Resolved: \(album.tracks.count)")

      tracksState = .loaded(album.tracks.positionSorted)
    } catch is CancellationError {
      // No-op.
    } catch {
      logger.error("Error: \(error.localizedDescription)", error: error)
      tracksState = .failed(.init())
    }
  }

  func fetchSummary(
    for album: Album,
    cutoff: Date = .now.subtracting(.months(1)),
  ) async {
    guard let artist = album.artist else {
      assertionFailure("Received album with no artist, ID: \(album.discogsId)")
      summaryState = .failed(.init())
      return
    }

    let needsArtistSummary = artist.summary.map { $0.fetchedAt < cutoff } ?? true
    let needsAlbumSummary = album.summary.map { $0.fetchedAt < cutoff } ?? true

    guard needsArtistSummary || needsAlbumSummary else {
      summaryState = .loaded((artist.summary, album.summary))
      return
    }

    summaryState = .loading

    let artistId = artist.discogsId
    let albumId = album.discogsId

    do {
      async let artistTask =
        needsArtistSummary
        ? fetchSummary(for: .artist(id: artistId))
        : nil

      async let albumTask =
        needsAlbumSummary
        ? fetchSummary(for: .album(id: albumId))
        : nil

      let (artistDto, albumDto) = try await (
        artistTask,
        albumTask,
      )

      try Task.checkCancellation()

      let fetchedAt: Date = .now

      if let artistDto {
        artist.summary =
          artist.summary?.refreshed(with: fetchedAt)
          ?? Summary(dto: artistDto, fetchedAt: fetchedAt)
      }
      if let albumDto {
        album.summary =
          album.summary?.refreshed(with: fetchedAt)
          ?? Summary(dto: albumDto, fetchedAt: fetchedAt)
      }

      summaryState = .loaded((artist.summary, album.summary))
    } catch is CancellationError {
      // No-op.
    } catch {
      logger.error("Error: \(error.localizedDescription)", error: error)
      summaryState = .failed(.init())
    }
  }

  private func fetchSummary(
    for kind: ModelKind
  ) async throws -> WikipediaExtractDto? {
    let response: WikipediaResponseDto

    switch kind {
    case .artist(let artistId):
      response = try await apiClient.fetchArtistSummary(id: artistId)

    case .album(let albumId):
      response = try await apiClient.fetchAlbumSummary(id: albumId)
    }

    return response.summary
  }

  private enum ModelKind {
    case artist(id: Int)
    case album(id: Int)
  }
}

extension Summary {
  fileprivate func refreshed(with fetchedAt: Date) -> Self {
    self.fetchedAt = fetchedAt
    return self
  }
}

extension Array where Element == Track {
  fileprivate var positionSorted: [Track] {
    sorted(using: KeyPathComparator(\.position, comparator: .localizedStandard))
  }
}

struct TracksError: LocalizedError {
  var errorDescription: String? {
    ""
  }
}

struct SummaryError: LocalizedError {
  var errorDescription: String? {
    ""
  }
}
