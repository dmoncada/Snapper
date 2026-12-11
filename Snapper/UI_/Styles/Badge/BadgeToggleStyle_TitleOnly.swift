import SwiftUI

struct BadgeToggleStyle: ToggleStyle {
  private func textStyle(_ configuration: Configuration) -> some ShapeStyle {
    configuration.isOn
      ? .themePrimaryInverted
      : .themePrimary
  }

  private func lineStyle(_ configuration: Configuration) -> some ShapeStyle {
    configuration.isOn
      ? .accent
      : .themeSeparator
  }

  private func fillStyle(_ configuration: Configuration) -> some ShapeStyle {
    configuration.isOn
      ? .accent
      : .clear
  }

  func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      configuration.label
        .badgeStyle(
          textStyle: textStyle(configuration),
          lineStyle: lineStyle(configuration),
          fillStyle: fillStyle(configuration),
        )
        .animation(nil, value: configuration.isOn)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
  }
}

extension ToggleStyle where Self == BadgeToggleStyle {
  static var badge: Self {
    Self()
  }
}

#if DEBUG
#Preview {
  @Previewable @State var isOn1 = false
  @Previewable @State var isOn2 = false

  WithColorSchemes {
    VStack(spacing: 12) {
      Toggle("Title and Icon", systemImage: "checkmark", isOn: $isOn1)
        .toggleStyle(.badge)
        .controlSize(.large)
        .imageScale(.small)

      Toggle("Title Only", isOn: $isOn2)
        .toggleStyle(.badge)
        .controlSize(.small)
    }
    .frame(maxWidth: .infinity)
    .padding()
  }
}
#endif
