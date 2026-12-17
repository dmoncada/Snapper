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
    case noSearchResults(String)
  }

  var searchText = ""
  var selectedFilters: Set<AlbumHistoryFilter> = [.all]
  var sort = SortModel()

  var isSelecting = false
  var selectedIds: Set<Snap.ID> = []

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
    let snaps: [Snap] = context.fetchAll()
    let genres = Set(snaps.flatMap(\.album.genres).map(\.name))

    for genre in genres where AlbumGenre(rawValue: genre) == nil {
      if unknownGenres.insert(genre).inserted {
        logger.warning("Unknown genre: \(genre)")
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
    let activeFilters = selectedFilters.subtracting([.all])

    if activeFilters.isEmpty {
      return .History.title
    }

    if activeFilters == [.favorites] {
      return .filtersFavorites
    }

    if activeFilters.contains(.favorites) {
      return .filtersMultiFilters
    }

    if activeFilters.count > 1 {
      return .filtersMultiGenres
    }

    if case .genre(let genre) = activeFilters.first {
      return .string(genre)
    }

    return .History.title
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

  var descriptor: FetchDescriptor<Snap> {
    let favoritesOnly = selectedFilters.contains(.favorites)

    let isFavorite = #Predicate<Snap> { snap in
      favoritesOnly == false || snap.isFavorite
    }

    let isMatch = #Predicate<Snap> { snap in
      searchText.isEmpty
        || snap.album.title.localizedStandardContains(searchText)
        || snap.album.artists.contains(where: { artist in
          artist.name.localizedStandardContains(searchText)
        })
    }

    let selectedGenreNames = selectedFilters.compactMap { filter in
      if case .genre(let name) = filter { return name }
      return nil
    }

    let isGenre: Predicate<Snap>
    if selectedGenreNames.isEmpty {
      isGenre = #Predicate { _ in true }
    } else {
      isGenre = #Predicate { snap in
        snap.album.genres.contains { genre in
          selectedGenreNames.contains(genre.name)
        }
      }
    }

    var descriptor = FetchDescriptor<Snap>(
      predicate: #Predicate { snap in
        isFavorite.evaluate(snap)
          && isMatch.evaluate(snap)
          && isGenre.evaluate(snap)
      }
    )

    let criterion = sort.criterion
    let order = sort.getOrder(for: criterion)
    let sortDescriptor: SortDescriptor<Snap>

    switch criterion {
    case .dateFound:
      sortDescriptor = SortDescriptor(
        \.capturedAt,
        order: order == .newestFirst ? .reverse : .forward,
      )

    case .albumTitle:
      sortDescriptor = SortDescriptor(
        \.album.title,
        order: order == .ascending ? .forward : .reverse,
      )

    case .artistName:
      sortDescriptor = SortDescriptor(
        \.album.artist?.name,
        order: order == .ascending ? .forward : .reverse,
      )
    }

    descriptor.sortBy = [sortDescriptor]

    return descriptor
  }

  var albumCount: Int {
    context.getCount(for: Snap.self)
  }

  var filteredCount: Int {
    context.getCount(using: descriptor)
  }

  var emptyState: EmptyState? {
    if filteredCount > 0 {
      return nil
    }

    if albumCount == 0 {
      return .noAlbums
    }

    if searchText.isEmpty == false {
      return .noSearchResults(searchText)
    }

    return .noFilterResults
  }

  var currentOrder: Binding<SortOrder> {
    Binding(
      get: { self.sort.getOrder(for: self.sort.criterion) },
      set: { self.sort.setOrder($0, for: self.sort.criterion) },
    )
  }

  var filteredIds: Set<Snap.ID> {
    if let albums = try? context.fetch(descriptor) {
      return Set(albums.map(\.id))
    }

    return []
  }

  var allSelected: Bool {
    if selectedIds.isEmpty { return false }

    let ids = filteredIds

    return ids.isEmpty == false && ids.isSubset(of: selectedIds)
  }

  func selectAll(_ ids: Set<Snap.ID>) {
    selectedIds.formUnion(ids)
  }

  func deselectAll(_ ids: Set<Snap.ID>) {
    selectedIds.subtract(ids)
  }

  func clearSelection() {
    selectedIds.removeAll()
    isSelecting = false
  }

  func delete(_ snap: Snap) {
    performDelete([snap])
  }

  func batchDelete(ids: Set<Snap.ID>) {
    let history: [Snap] = context.fetchAll()
    performDelete(history.filter { ids.contains($0.id) })
    clearSelection()
  }

  private func performDelete(_ snaps: [Snap]) {
    do {
      try SnapCatalog.cascadingDelete(snaps, in: context)
      WidgetCenter.shared.reloadAllTimelines()
      refreshAvailableFilters()
    } catch {
      logger.error("History save failed: \(error.localizedDescription).", error: error)
    }
  }
}
