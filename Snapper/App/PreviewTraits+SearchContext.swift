#if DEBUG
import Logging
import SwiftData
import SwiftUI

enum SearchContextKind {
  case live
  case slow
  case fail
  case stub(count: Int = 10)
}

struct SearchContextModifier: PreviewModifier {
  static func makeSharedContext() throws -> ModelContainer {
    try SampleDataStore.makeContainer()
  }

  let kind: SearchContextKind

  func body(content: Content, context: ModelContainer) -> some View {
    SearchPreview(
      content: content,
      context: context,
      kind: kind,
    )
  }
}

private struct SearchPreview: View {
  let content: PreviewModifierContent
  let context: ModelContainer

  @State private var searchViewModel: AlbumSearchViewModel
  @State private var detailViewModel: AlbumDetailViewModel
  @State private var locationCoordinator: AlbumLocationCaptureCoordinator

  init(
    content: PreviewModifierContent,
    context: ModelContainer,
    kind: SearchContextKind,
  ) {
    self.content = content
    self.context = context

    let apiClient: ApiClient

    switch kind {
    case .live: apiClient = .live
    case .slow: apiClient = .slow
    case .fail: apiClient = .fail
    case .stub(let count): apiClient = .stub(context, count: count)
    }

    let logger2: Logger = .preview("search")
    let logger1: Logger = .preview("detail")

    _searchViewModel = State(
      initialValue: .init(logger: logger1, apiClient: apiClient, defaultDuration: .zero)
    )
    _detailViewModel = State(
      initialValue: .init(logger: logger2, apiClient: apiClient)
    )
    _locationCoordinator = State(
      initialValue: .init(locator: .stub(.newYork))
    )
  }

  var body: some View {
    content
      .modelContainer(context)
      .environment(searchViewModel)
      .environment(detailViewModel)
      .environment(locationCoordinator)
      .environment(\.previewPlayer, .live)
  }
}

extension PreviewTrait where T == Preview.ViewTraits {
  @MainActor static var withSearchContext: Self =
    .modifier(SearchContextModifier(kind: .stub(count: 10)))

  @MainActor static func withSearchContext(kind: SearchContextKind) -> Self {
    .modifier(SearchContextModifier(kind: kind))
  }
}
#endif
