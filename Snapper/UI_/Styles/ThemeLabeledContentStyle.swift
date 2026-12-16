import SwiftUI

struct ThemeLabeledContentStyle: LabeledContentStyle {
  let alignment: VerticalAlignment

  func makeBody(configuration: Configuration) -> some View {
    HStack(alignment: alignment) {
      configuration.label
        // .font(Typography.Content.body)
        .foregroundStyle(.primary)
        .multilineTextAlignment(.leading)

      Spacer()

      configuration.content
        // .font(Typography.Content.body)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.trailing)
    }
  }
}

extension LabeledContentStyle where Self == ThemeLabeledContentStyle {
  static var withThemeFont: Self {
    Self(alignment: .center)
  }

  static func withThemeFont(alignment: VerticalAlignment = .center) -> Self {
    Self(alignment: alignment)
  }
}
