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
        .font(Typography.Unavailable.content.level1)
    } description: {
      description
        .font(Typography.Unavailable.content.level2)
        .foregroundStyle(.themeSecondary)
    } actions: {
      actions()
        .labelStyle(.badge(appearance: .highlighted))
    }
    .foregroundStyle(
      .themePrimary,
      .accent.secondary,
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
