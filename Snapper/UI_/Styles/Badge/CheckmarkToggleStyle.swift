import SwiftUI

struct CheckmarkToggleStyle: ToggleStyle {
  let appearance: BadgeAppearance

  func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      HStack {
        configuration.label
          .frame(maxWidth: .infinity, alignment: .leading)
          .multilineTextAlignment(.leading)

        AnimatedBadgeIcon(
          isOn: configuration.isOn,
          icon: Image(systemName: "checkmark"),
        )
        .badgeStyle(appearance: configuration.isOn ? appearance : .default)
        // .animation(nil, value: configuration.isOn)
        .accessibilityHidden(true)
      }
      // .frame(minHeight: 44)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .sensoryFeedback(
      .selection,
      trigger: configuration.isOn,
    )
    .accessibilityRepresentation {
      Toggle(configuration)
        .toggleStyle(.switch)
    }
  }
}

extension ToggleStyle where Self == CheckmarkToggleStyle {
  static var checkmark: Self {
    Self(appearance: .default)
  }

  static func checkmark(appearance: BadgeAppearance) -> Self {
    Self(appearance: appearance)
  }
}
