import SwiftUI

struct AnimatedBadgeIcon<Icon: View>: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  let isOn: Bool
  let icon: Icon

  var body: some View {
    ZStack {
      icon.hidden()

      if isOn {
        icon.transition(
          AsymmetricTransition(
            insertion: .symbolEffect(.drawOn),
            removal: .identity,
          )
        )
      }
    }
    .animation(
      isOn && reduceMotion == false
        ? .default
        : nil,
      value: isOn,
    )
  }
}
