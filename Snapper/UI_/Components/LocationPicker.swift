import Foundation
import MapKit
import SwiftUI

struct LocationPickerSheet: View {
  @Environment(\.dismiss) private var dismiss

  @State private var isDismissing = false

  @Binding var selection: String?

  private var hasSelection: Bool {
    selection != nil
  }

  private var title: LocalizedStringResource {
    selection == nil
      ? .Spatial.searchTitleAdd
      : .Spatial.searchTitleEdit
  }

  private var pickerSelection: Binding<String?> {
    Binding(
      get: { selection },
      set: { placeId in
        if isDismissing { return }
        selection = placeId
      },
    )
  }

  var body: some View {
    NavigationStack {
      LocationPicker(
        selection: pickerSelection,
        onSelect: close,
      )
      .navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .withNavigationBarAppearance()
      .toolbar { toolbarContent }
    }
    .presentationDetents([.large])
    .withSheetBackgroundMaterial()
  }

  @ToolbarContentBuilder
  private var toolbarContent: some ToolbarContent {
    ToolbarItem(placement: .cancellationAction) {
      Button(role: .cancel) {
        close()
      }
    }
    if hasSelection {
      ToolbarItem(placement: .destructiveAction) {
        Button(role: .destructive) {
          if isDismissing { return }
          selection = nil
          close()
        }
        .tint(.red)
      }
    }
  }

  private func close() {
    if isDismissing { return }
    isDismissing = true
    dismiss()
  }
}

struct LocationPicker: View {
  @Environment(\.recordStoreLocator) private var locator

  @State private var search = LocationPickerSearch()
  @State private var resolvedPlaceId: String?
  @State private var currentItem: MKMapItem?

  @Binding var selection: String?

  let onSelect: () -> Void

  init(
    selection: Binding<String?>,
    onSelect: @escaping () -> Void = {},
  ) {
    self._selection = selection
    self.onSelect = onSelect
  }

  var body: some View {
    @Bindable var search = search

    let request = search.request

    ScrollView {
      VStack(alignment: .leading, spacing: Spacing.lg) {
        if let selection {
          ThemeSection {
            Section(.Spatial.searchSectionsCurrentHeader) {
              if resolvedPlaceId != selection {
                ProgressView()
                  .progressViewStyle(.inline)
              } else if let currentItem {
                LocationPickerResultLabel(item: currentItem)
                  .symbolVariant(.fill)
              } else {
                Label(.Spatial.searchStateFailed, systemImage: "xmark.circle.fill")
                  .foregroundStyle(.secondary)
              }
            }
          }
        }

        if search.query.isEmpty == false {
          ThemeSection {
            Section(.Spatial.searchSectionsResultsHeader) {
              LocationPickerResults(
                state: search.state,
                onCompletion: search.resolve,
                onSelect: { select($0) },
              )
            }
          }
        }
      }
      .frame(
        maxWidth: .infinity,
        maxHeight: .infinity,
        alignment: .topLeading,
      )
      .padding(Padding.xl)
    }
    .searchable(
      text: $search.text,
      placement: .navigationBarDrawer(displayMode: .always),
      prompt: .Spatial.searchPlaceholder,
    )
    .task(id: request?.id) {
      await findLocations(request)
    }
    .task(id: selection) {
      await resolveSelection(selection)
    }
    .onSubmit(of: .search) {
      search.submit()
    }
    .onDisappear {
      search.cancel()
    }
    .scrollDismissesKeyboard(.interactively)
  }

  private func findLocations(_ request: LocationPickerSearch.Request?) async {
    guard
      let request,
      let item = await search.findLocations(for: request),
      request.id == search.request?.id,
      Task.isCancelled == false
    else { return }

    select(item)
  }

  private func resolveSelection(_ placeId: String?) async {
    guard
      Task.isCancelled == false,
      selection == placeId
    else { return }

    guard let placeId else {
      resolvedPlaceId = nil
      currentItem = nil
      return
    }

    guard resolvedPlaceId != placeId else {
      return
    }

    let item = try? await locator.resolve(placeId: placeId)

    guard
      Task.isCancelled == false,
      selection == placeId
    else { return }

    resolvedPlaceId = placeId
    currentItem = item
  }

  private func select(_ item: MKMapItem) {
    guard let placeId = item.identifier?.rawValue else {
      return
    }

    search.cancel()
    selection = placeId
    resolvedPlaceId = placeId
    currentItem = item
    onSelect()
  }
}

private struct LocationPickerResults: View {
  let state: LocationPickerSearch.State
  let onCompletion: (MKLocalSearchCompletion) -> Void
  let onSelect: (MKMapItem) -> Void

  var body: some View {
    switch state {
    case .searching:
      LoadingState()

    case .suggested(let suggestions) where suggestions.isEmpty:
      EmptyState()

    case .completed(let results) where results.isEmpty:
      EmptyState()

    case .failed:
      FailedState()

    case .suggested(let suggestions):
      ForEach(suggestions) { suggestion in
        Button {
          onCompletion(suggestion.completion)
        } label: {
          LocationPickerResultLabel(
            title: suggestion.completion.title,
            subtitle: suggestion.completion.subtitle,
          )
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }

    case .completed(let results):
      ForEach(results) { result in
        Button {
          onSelect(result.item)
        } label: {
          LocationPickerResultLabel(item: result.item)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }
    }
  }

  private struct LoadingState: View {
    var body: some View {
      ProgressView(.Spatial.searchStateSearching)
        .progressViewStyle(.inline)
    }
  }

  private struct EmptyState: View {
    var body: some View {
      Label(.Spatial.searchStateEmpty, systemImage: "mappin.slash.circle")
        .foregroundStyle(.secondary)
    }
  }

  private struct FailedState: View {
    var body: some View {
      Label(.Spatial.searchStateFailed, systemImage: "xmark.circle.fill")
        .foregroundStyle(.secondary)
    }
  }
}

extension MKMapItem {
  fileprivate var shortAddress: String? {
    address?.shortAddress
  }

  fileprivate var fullAddress: String? {
    addressRepresentations?.fullAddress(includingRegion: true, singleLine: true)
      ?? address?.fullAddress
  }
}

private struct CenteredLabelStyle: LabelStyle {
  fileprivate func makeBody(configuration: Configuration) -> some View {
    HStack(alignment: .center) {
      configuration.icon
      configuration.title
    }
  }
}

private struct LocationPickerResultLabel: View {
  let title: String?
  let subtitle: String?

  init(title: String?, subtitle: String?) {
    self.title = title
    self.subtitle = subtitle
  }

  init(item: MKMapItem, fullAddress: Bool = false) {
    let address =
      fullAddress
      ? item.fullAddress
      : item.shortAddress

    self.init(
      title: item.name ?? address,
      subtitle: address,
    )
  }

  private var resource: LocalizedStringResource {
    if let title {
      return .string(title)
    }

    return .Spatial.searchResultsUnnamed
  }

  var body: some View {
    Label {
      VStack(alignment: .leading) {
        Text(resource)

        if let subtitle, subtitle.isEmpty == false, subtitle != title {
          Text(subtitle)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
    } icon: {
      Image(systemName: "mappin.circle")
        .foregroundStyle(.tint)
    }
    .frame(
      maxWidth: .infinity,
      alignment: .leading,
    )
    .labelStyle(CenteredLabelStyle())
  }
}

@MainActor
@Observable
private final class LocationPickerSearch: NSObject {
  struct Request: Identifiable {
    let id = UUID()
    let request: MKLocalSearch.Request
    let selectsSingleResult: Bool
  }

  struct Suggestion: Identifiable {
    let id = UUID()
    let completion: MKLocalSearchCompletion
  }

  struct Result: Identifiable {
    let id = UUID()
    let item: MKMapItem
  }

  enum State {
    case searching
    case suggested([Suggestion])
    case completed([Result])
    case failed(Error)
  }

  var text = "" {
    didSet {
      guard query != oldValue.trimmingCharacters(in: .whitespacesAndNewlines) else {
        return
      }

      cancel()

      if query.isEmpty {
        state = .searching
      }

      completer.queryFragment = query
    }
  }

  var query: String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private(set) var state = State.searching
  private(set) var request: Request?

  private let completer = MKLocalSearchCompleter()

  @ObservationIgnored private var activeSearch: MKLocalSearch?

  override init() {
    super.init()
    completer.resultTypes = [.address, .pointOfInterest]
    completer.delegate = self
  }

  func resolve(_ completion: MKLocalSearchCompletion) {
    beginLookup(
      MKLocalSearch.Request(completion: completion),
      selectsSingleResult: true,
    )
  }

  func submit() {
    if query.isEmpty { return }

    beginLookup(
      MKLocalSearch.Request(naturalLanguageQuery: query),
      selectsSingleResult: false,
    )
  }

  private func beginLookup(
    _ mapkitRequest: MKLocalSearch.Request,
    selectsSingleResult: Bool,
  ) {
    cancel()

    request = Request(
      request: mapkitRequest,
      selectsSingleResult: selectsSingleResult,
    )

    if selectsSingleResult == false {
      state = .searching
    }
  }

  func findLocations(for request: Request) async -> MKMapItem? {
    guard
      request.id == self.request?.id,
      Task.isCancelled == false
    else { return nil }

    let search = MKLocalSearch(request: request.request)

    activeSearch = search
    defer {
      if activeSearch === search {
        activeSearch = nil
      }
    }

    do {
      let response = try await search.start()

      guard
        activeSearch === search,
        Task.isCancelled == false
      else { return nil }

      let items = response.mapItems.filter { $0.identifier != nil }

      if request.selectsSingleResult, items.count == 1 {
        return items.first
      }

      state = .completed(items.map(Result.init(item:)))
    } catch {
      guard
        activeSearch === search,
        Task.isCancelled == false
      else { return nil }

      let mapkitError = error as? MKError

      state =
        mapkitError?.code == .placemarkNotFound
        ? .completed([])
        : .failed(error)
    }

    return nil
  }

  func cancel() {
    completer.cancel()
    activeSearch?.cancel()
    activeSearch = nil
    request = nil
  }
}

extension LocationPickerSearch: MKLocalSearchCompleterDelegate {
  func completerDidUpdateResults(
    _ completer: MKLocalSearchCompleter
  ) {
    guard
      request == nil,
      query.isEmpty == false,
      completer.queryFragment == query
    else { return }

    let suggestions = completer.results.map(Suggestion.init(completion:))

    state = .suggested(suggestions)
  }

  func completer(
    _ completer: MKLocalSearchCompleter,
    didFailWithError error: any Error,
  ) {
    guard
      request == nil,
      query.isEmpty == false,
      completer.queryFragment == query
    else { return }

    let mapkitError = error as? MKError

    state =
      mapkitError?.code == .placemarkNotFound
      ? .suggested([])
      : .failed(error)
  }
}

#if DEBUG
#Preview {
  @Previewable @State var isPresented = true
  @Previewable @State var selection: String? = "I9E96504C03975E8D"

  Form {
    Section("Selection") {
      if let selection {
        Text(verbatim: selection)
      } else {
        Text(verbatim: "nil")
          .foregroundStyle(.secondary)
      }
    }

    Button("Choose Location", systemImage: "mappin.and.ellipse") {
      isPresented = true
    }
  }
  .sheet(isPresented: $isPresented) {
    LocationPickerSheet(selection: $selection)
      .environment(\.recordStoreLocator, .live)
  }
}
#endif
