import Logging
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AlbumSearchViewModel {
  enum SearchKind {
    case term(String)
    case barcode(String)
  }

  var searchText = ""

  private(set) var searchState:
    LoadingState<
      [AlbumSearchCandidate],
      AlbumSearchError
    > = .ready

  private(set) var fetchState:
    LoadingState<
      Album,
      AlbumFetchError
    > = .ready

  private let logger: Logger
  private let apiClient: any ApiClient
  private let recognizer: any ImageRecognizing
  private let defaultDuration: Duration

  init(
    logger: Logger = .current,
    apiClient: any ApiClient = .null,
    recognizer: any ImageRecognizing = .null,
    defaultDuration: Duration = .seconds(1),
  ) {
    self.logger = logger
    self.apiClient = apiClient
    self.recognizer = recognizer
    self.defaultDuration = defaultDuration
  }

  var title: LocalizedStringResource {
    .Search.title
  }

  var subtitle: LocalizedStringResource {
    .Search.stateReady
  }

  func search(
    by kind: SearchKind,
    debounce duration: Duration? = nil,
    limit: Int = 10,
    locale: Locale = .current,
  ) async {
    var term: String?
    var barcode: String?

    switch kind {
    case .term(let value): term = value
    case .barcode(let value): barcode = value
    }

    if term.isNilOrEmpty && barcode.isNilOrEmpty {
      searchState = .ready
      return
    }

    searchState = .loading

    do {
      try await Task.sleep(for: duration ?? defaultDuration)
      try Task.checkCancellation()

      var candidates = try await apiClient.searchAlbums(term: term, barcode: barcode, limit: limit)
      try Task.checkCancellation()

      if case .barcode = kind, let countryCode = locale.region?.identifier {
        candidates = candidates.preferredCountryFirst(countryCode)
      }

      for genre in Set(candidates.flatMap(\.genres)) where AlbumGenre(rawValue: genre) == nil {
        logger.warning("Unknown genre: \(genre)")
      }

      let results = candidates.map { AlbumSearchCandidate(response: $0, barcode: barcode) }

      logger.info("Found: \(results.count) albums for: '\(term ?? barcode ?? "nil")'")

      searchState = .loaded(results)
    } catch is CancellationError {
      // No-op.
    } catch {
      logger.error("Search error: \(error.localizedDescription)", error: error)
      searchState = .failed(.generic)
    }
  }

  func detect(
    in data: Data,
    limit: Int = 10,
    locale: Locale = .current,
  ) async {
    searchState = .loading

    do {
      let result = try await recognizer.recognize(in: data)
      try Task.checkCancellation()

      guard let barcode = result.barcode else {
        searchState = .failed(.detection)
        return
      }

      return await search(by: .barcode(barcode), debounce: .zero, limit: limit, locale: locale)
    } catch is CancellationError {
      // No-op.
    } catch {
      logger.error("Detection error: \(error.localizedDescription)", error: error)
      searchState = .failed(.generic)
    }
  }

  func fetchAlbum(id: Int, context: ModelContext) async {
    fetchState = .loading

    do {
      let response = try await apiClient.fetchAlbum(id: id)
      try Task.checkCancellation()

      let album = Album(dto: response)

      album.artists = try ArtistCatalog.resolve(for: response.artists, in: context)
      album.genres = try GenreCatalog.resolve(for: response.genres, in: context)

      fetchState = .loaded(album)
    } catch is CancellationError {
      // No-op.
    } catch {
      logger.error("Fetch error: \(error.localizedDescription)", error: error)
      fetchState = .failed(.generic)
    }
  }
}

extension Array where Element == AlbumSearchResultDto {
  func preferredCountryFirst(_ countryCode: String) -> [AlbumSearchResultDto] {
    let code = countryCode.uppercased()
    let local = filter { $0.countryInfo?.alpha2.uppercased() == code }
    let other = filter { $0.countryInfo?.alpha2.uppercased() != code }
    return local + other
  }
}

enum AlbumSearchError: LocalizedError {
  case generic
  case detection

  var errorDescription: String? {
    String(localized: resource)
  }

  private var resource: LocalizedStringResource {
    switch self {
    case .generic: .Search.stateFailedGeneric
    case .detection: .Search.stateFailedDetection
    }
  }
}

enum AlbumFetchError: LocalizedError {
  case generic

  var errorDescription: String? {
    switch self {
    case .generic:
      String(localized: .Search.stateFailedGeneric)
    }
  }
}

extension Optional where Wrapped == String {
  fileprivate var isNilOrEmpty: Bool {
    self?.isEmpty != false
  }
}
