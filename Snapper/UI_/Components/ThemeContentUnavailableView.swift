import SwiftUI

enum ThemeContentUnavailableView {
  static func empty<Actions: View>(
    _ title: LocalizedStringResource,
    description: LocalizedStringResource,
    @ViewBuilder actions: () -> Actions = { EmptyView() },
  ) -> some View {
    styled(
      title,
      systemImage: "tray.fill",
      description: Text(description),
      actions: actions,
    )
  }

  static func search<Actions: View>(
    text: String,
    @ViewBuilder actions: () -> Actions = { EmptyView() },
  ) -> some View {
    styled(
      .searchNoResultsTitle(text: text),
      systemImage: "magnifyingglass",
      description: Text(.searchNoResultsDescription),
      actions: actions,
    )
  }

  static func error<Actions: View>(
    _ error: LocalizedError,
    @ViewBuilder actions: () -> Actions = { EmptyView() },
  ) -> some View {
    styled(
      .errorTitle,
      systemImage: "xmark.circle.fill",
      description: Text(error.localizedDescription),
      actions: actions,
    )
  }

  private static func styled<Actions: View>(
    _ title: LocalizedStringResource,
    systemImage: String,
    description: Text,
    @ViewBuilder actions: () -> Actions = { EmptyView() },
  ) -> some View {
    ContentUnavailableView {
      Label(title, systemImage: systemImage)
        .font(.zillaSlab(.title2).bold())
        .foregroundStyle(.primary)
    } description: {
      description
        .font(.gillSans(.title3))
        .foregroundStyle(.secondary)
    } actions: {
      actions()
        .labelStyle(.badge(appearance: .highlighted))
    }
    .foregroundStyle(
      .themePrimary,
      .accent,
    )
  }
}

#if DEBUG
#Preview("Empty") {
  ThemeContentUnavailableView.empty("Empty", description: "Description") {
    Button("Retry", systemImage: "arrow.circlepath") {}
  }
}
#Preview("Search") {
  ThemeContentUnavailableView.search(text: "Preview")
}
#Preview("Error") {
  ThemeContentUnavailableView.error(.preview)
}
#endif
