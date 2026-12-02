import Foundation
import Observation

@MainActor
@Observable
final class AlbumScanFlowModel {
  var entry: AlbumSearchCandidate?

  private(set) var scanGeneration = 0
  private(set) var lookupGeneration = 0

  private(set) var message: LocalizedStringResource?

  private(set) var didSave = false
  private(set) var isSearching = false

  private var barcode: String?
  private var isClosed = false

  private let apiClient: any ApiClient

  // init(apiClient: any ApiClient = .null) {
  init(apiClient: any ApiClient = .live) {
    self.apiClient = apiClient
  }

  func accept(_ barcode: String) {
    guard !isClosed, self.barcode == nil else { return }
    self.barcode = barcode
    retry()
  }

  func retry() {
    guard !isClosed, barcode != nil else { return }
    message = nil
    isSearching = true
    lookupGeneration += 1
  }

  func lookup(locale: Locale = .current) async {
    guard
      !isClosed,
      isSearching,
      let barcode
    else { return }

    let generation = lookupGeneration

    do {
      var response = try await apiClient.searchAlbums(term: nil, barcode: barcode, limit: 10)
      try Task.checkCancellation()

      if let countryCode = locale.region?.identifier {
        response = response.preferredCountryFirst(countryCode)
      }

      guard
        !isClosed,
        generation == lookupGeneration
      else { return }

      isSearching = false

      guard let first = response.first else {
        message = "No albums found for this barcode."
        return
      }

      entry = AlbumSearchCandidate(response: first, barcode: barcode)
    } catch {
      guard
        !Task.isCancelled,
        !isClosed, generation == lookupGeneration
      else { return }

      message = "Could not look up this barcode: \(error.localizedDescription)"
      isSearching = false
    }
  }

  func markSaved() {
    didSave = true
  }

  func reset() {
    if isClosed { return }
    barcode = nil

    entry = nil
    message = nil
    isSearching = false

    scanGeneration += 1
    lookupGeneration += 1
  }

  func close() {
    isClosed = true
    isSearching = false
    lookupGeneration += 1
  }
}
