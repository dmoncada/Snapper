import SwiftUI

struct GlassAppearance {
  let foreground: Color
  let background: Color

  static let highlighted = Self(
    foreground: .themePrimaryActive,
    background: .themeSurface1,
  )
}

struct GlassButtonStyle<S: Shape>: ButtonStyle {
  let appearance: GlassAppearance
  let shape: S

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .padding(Padding.md)
      .glassEffect(
        .clear.tint(appearance.background),
        in: shape,
      )
      .foregroundStyle(appearance.foreground)
  }
}

extension ButtonStyle where Self == GlassButtonStyle<AnyShape> {
  static func glass<S: Shape>(
    appearance: GlassAppearance,
    in shape: S,
  ) -> GlassButtonStyle<S> {
    .init(
      appearance: appearance,
      shape: shape,
    )
  }
}
