import SwiftUI

extension Divider {
  func withThemeDividerStyle() -> some View {
    self
      .frame(height: LineWidth.hairline)
      .overlay(Color.themeSeparator)
  }
}
