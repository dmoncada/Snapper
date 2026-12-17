import Logging
import SwiftData

struct TestDependencies: AppDependencies {
  let modelContainer: ModelContainer

  let apiClient: any ApiClient
  let previewPlayer: any PreviewPlaying
  let imageRecognizer: any ImageRecognizing
  let locationProvider: any LocationProviding
  let recordStoreLocator: any RecordStoreLocating

  let searchViewModel: AlbumSearchViewModel
  let detailViewModel: AlbumDetailViewModel
  let historyViewModel: AlbumHistoryViewModel
  let spatialViewModel: AlbumSpatialViewModel
  let locationCoordinator: AlbumLocationCaptureCoordinator

  init(limit: Int = 10) {
    let searchContainer: ModelContainer
    let historyContainer: ModelContainer

    do {
      searchContainer = try SampleDataStore.makeContainer(named: "search", limit: limit)
      historyContainer = try SampleDataStore.makeContainer(named: "albums", limit: limit)
    } catch {
      fatalError("Unable to create schema.")
    }

    LoggingSystem.bootstrap { _ in
      SwiftLogNoOpLogHandler()
    }

    modelContainer = historyContainer

    let searchClient: ApiClient = .stub(searchContainer)
    let historyClient: ApiClient = .stub(historyContainer)

    apiClient = historyClient

    previewPlayer = .null
    imageRecognizer = .null
    locationProvider = .null
    recordStoreLocator = .live

    let context = modelContainer.mainContext

    searchViewModel = .init(apiClient: searchClient, recognizer: imageRecognizer)
    detailViewModel = .init(apiClient: historyClient)
    historyViewModel = .init(context: context)
    spatialViewModel = .init(context: context, storeLocator: recordStoreLocator)
    locationCoordinator = .init(locator: locationProvider, storeLocator: recordStoreLocator)
  }
}
