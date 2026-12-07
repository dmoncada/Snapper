import SwiftUI

struct BadgeModifier: ViewModifier {
  @Environment(\.controlSize) private var controlSize

  @ScaledMetric(relativeTo: .body) private var scaledPadding = Padding.md

  func body(content: Content) -> some View {
    content
      .padding(scaledPadding)
      .font(Typography.Badge.for(controlSize))
      .foregroundStyle(.primary)
      .background {
        RoundedRectangle(cornerRadius: Radius.badge)
          .fill(.secondary)
          .stroke(.tertiary, lineWidth: LineWidth.sm)
      }
  }
}

extension View {
  func badgeStyle<
    TextStyle: ShapeStyle,
    LineStyle: ShapeStyle,
    FillStyle: ShapeStyle,
  >(
    textStyle: TextStyle = .themePrimary,
    lineStyle: LineStyle = .themeSeparator,
    fillStyle: FillStyle = .clear,
  ) -> some View {
    modifier(BadgeModifier())
      .foregroundStyle(
        textStyle,
        fillStyle,
        lineStyle,
      )
  }

  func badgeStyle(appearance: BadgeAppearance) -> some View {
    modifier(BadgeModifier())
      .foregroundStyle(
        appearance.text,
        appearance.fill,
        appearance.line,
      )
  }
}

#if DEBUG
#Preview {
  WithColorSchemes {
    VStack {
      Text("Mini")
        .badgeStyle()
        .controlSize(.mini)

      Text("Regular")
        .badgeStyle(
          textStyle: .themeRed,
          lineStyle: .themeRed,
        )

      Text("Extra Large")
        .badgeStyle(appearance: .highlighted)
        .controlSize(.extraLarge)
    }
    .frame(maxWidth: .infinity)
    .padding()
  }
}
#endif
