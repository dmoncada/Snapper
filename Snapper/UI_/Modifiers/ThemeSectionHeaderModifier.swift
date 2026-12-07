import SwiftUI

struct ThemeSectionHeaderModifier: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(Typography.Section.header.level1)
      .foregroundStyle(Color.themePrimary)
  }
}

extension View {
  func withThemeSectionHeaderStyle() -> some View {
    modifier(ThemeSectionHeaderModifier())
  }
}
