import SwiftUI

struct InlineProgressViewStyle: ProgressViewStyle {
  enum ProgressIndicatorPlacement {
    case leading
    case trailing
  }

  let placement: ProgressIndicatorPlacement

  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: Spacing.sm) {
      if placement == .leading {
        ProgressView()
      }

      configuration.label

      if placement == .trailing {
        ProgressView()
      }
    }
  }
}

extension ProgressViewStyle where Self == InlineProgressViewStyle {
  static var inline: Self {
    Self(placement: .trailing)
  }

  static func inline(_ placement: InlineProgressViewStyle.ProgressIndicatorPlacement) -> Self {
    Self(placement: placement)
  }
}
