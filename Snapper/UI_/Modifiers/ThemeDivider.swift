import SwiftUI

extension Divider {
  func withThemeDividerStyle() -> some View {
    self
      .frame(height: LineWidth.md)
      .overlay(Color.themeSeparator)
  }
}
