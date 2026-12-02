import Logging
import SwiftData
import SwiftUI
import WidgetKit

@MainActor
@Observable
final class AlbumHistoryViewModel {
  enum EmptyState {
    case noAlbums
    case noFilterResults
    case noSearchResults
  }

  var searchText = ""
  var selectedFilters: Set<AlbumHistoryFilter> = [.all]
  var sort = SortModel()

  var isSelecting = false
  var selectedIds: Set<Album.ID> = []

  private(set) var availableFilters: [AlbumHistoryFilter] = [
    .all,
    .favorites,
  ]

  private let logger: Logger
  private let context: ModelContext
  private var unknownGenres = Set<String>()

  init(
    logger: Logger = .current,
    context: ModelContext,
  ) {
    self.logger = logger
    self.context = context
    refreshAvailableFilters()
  }

  func refreshAvailableFilters() {
    let albums: [Album] = context.fetchAll()
    let genres = Set(albums.flatMap(\.genres).map(\.name))

    for genre in genres where AlbumGenre(rawValue: genre) == nil {
      if unknownGenres.insert(genre).inserted {
        logger.warning("Unmapped album genre: \(genre)")
      }
    }

    availableFilters = [.all, .favorites] + genres.map(AlbumHistoryFilter.genre)
  }

  func sortedAvailableFilters(locale: Locale = .current) -> [AlbumHistoryFilter] {
    let genreFilters = availableFilters.filter { filter in
      if case .genre = filter { return true }
      return false
    }

    return
      [
        .all,
        .favorites,
      ]
      + genreFilters.sorted(by: \.resource, locale: locale)
  }

  subscript(isSelected filter: AlbumHistoryFilter) -> Bool {
    get { selectedFilters.contains(filter) }
    set {
      if newValue != selectedFilters.contains(filter) {
        toggleFilter(filter)
      }
    }
  }

  func toggleFilter(_ filter: AlbumHistoryFilter) {
    if filter == .all {
      selectedFilters = [.all]
      return
    }

    selectedFilters.remove(.all)

    if selectedFilters.contains(filter) {
      selectedFilters.remove(filter)
    } else {
      selectedFilters.insert(filter)
    }

    if selectedFilters.isEmpty {
      selectedFilters = [.all]
    }
  }

  var title: LocalizedStringResource {
    .History.title
  }

  var subtitle: LocalizedStringResource {
    if isSelecting, selectedIds.isEmpty == false {
      return .History.selected(count: selectedIds.count)
    }

    let filtersApplied = selectedFilters != [.all]

    if filtersApplied {
      return .History.subtitle(count: filteredCount)
    }

    return .History.subtitle(count: albumCount)
  }

  var descriptor: FetchDescriptor<Album> {
    let criterion = sort.criterion
    let order = sort.getOrder(for: criterion)

    let favoritesOnly = selectedFilters.contains(.favorites)

    let isFavorite = #Predicate<Album> { album in
      favoritesOnly == false || album.isFavorite
    }

    let isMatch = #Predicate<Album> { album in
      searchText.isEmpty
        || (album.artists.first?.name.localizedStandardContains(searchText) ?? false)
        || album.title.localizedStandardContains(searchText)
    }

    let selectedGenreNames = selectedFilters.compactMap { filter in
      if case .genre(let name) = filter { return name }
      return nil
    }

    let isGenre: Predicate<Album>
    if selectedGenreNames.isEmpty {
      isGenre = #Predicate { _ in true }
    } else {
      isGenre = #Predicate { album in
        album.genres.contains { genre in
          selectedGenreNames.contains(genre.name)
        }
      }
    }

    var descriptor = FetchDescriptor<Album>(
      predicate: #Predicate { album in
        isFavorite.evaluate(album)
          && isMatch.evaluate(album)
          && isGenre.evaluate(album)
      }
    )

    let sortDescriptor: SortDescriptor<Album>

    switch criterion {
    case .dateFound:
      sortDescriptor = SortDescriptor(
        \.selectedAt,
        order: order == .newestFirst ? .reverse : .forward,
      )

    case .albumTitle:
      sortDescriptor = SortDescriptor(
        \.title,
        order: order == .ascending ? .forward : .reverse,
      )

    case .artistName:
      sortDescriptor = SortDescriptor(
        \.artists.first?.name,
        order: order == .ascending ? .forward : .reverse,
      )
    }

    descriptor.sortBy = [sortDescriptor]

    return descriptor
  }

  var albumCount: Int {
    context.getCount(for: Album.self)
  }

  var filteredCount: Int {
    context.getCount(using: descriptor)
  }

  var emptyState: EmptyState? {
    guard filteredCount == 0 else { return nil }

    if albumCount == 0 {
      return .noAlbums
    }

    if searchText.isEmpty == false {
      return .noSearchResults
    }

    return .noFilterResults
  }

  var currentOrder: Binding<SortOrder> {
    Binding(
      get: { self.sort.getOrder(for: self.sort.criterion) },
      set: { self.sort.setOrder($0, for: self.sort.criterion) },
    )
  }

  var filteredIds: Set<Album.ID> {
    let albums = (try? context.fetch(descriptor)) ?? []

    return Set(albums.map(\.id))
  }

  var allSelected: Bool {
    if selectedIds.isEmpty { return false }

    let ids = filteredIds

    return ids.isEmpty == false && ids.isSubset(of: selectedIds)
  }

  func selectAll(_ ids: Set<Album.ID>) {
    selectedIds.formUnion(ids)
  }

  func deselectAll(_ ids: Set<Album.ID>) {
    selectedIds.subtract(ids)
  }

  func clearSelection() {
    selectedIds.removeAll()
    isSelecting = false
  }

  func delete(_ album: Album) {
    try? AlbumCatalog.delete([album], in: context)  // TODO: rollback on fail.

    refreshAvailableFilters()
    saveAndReloadWidget()
  }

  func batchDelete(ids: Set<Album.ID>) {
    let history: [Album] = context.fetchAll()
    let albums = history.filter { ids.contains($0.id) }

    try? AlbumCatalog.delete(albums, in: context)  // TODO: rollback on fail.

    refreshAvailableFilters()
    saveAndReloadWidget()
    clearSelection()
  }

  private func saveAndReloadWidget() {
    do {
      try context.save()
      WidgetCenter.shared.reloadTimelines(ofKind: "SnapperWidget")
    } catch {
      logger.error("History save failed.", error: error)
    }
  }
}
