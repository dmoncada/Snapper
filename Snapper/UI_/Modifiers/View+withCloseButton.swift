import SwiftUI

struct CloseButtonModifier: ViewModifier {
  @Environment(\.dismiss) private var dismiss

  let role: ButtonRole
  let action: () -> Void

  func body(content: Content) -> some View {
    content
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(role: role) {
            dismiss()
            action()
          }
        }
      }
  }
}

extension View {
  func withCloseButton(
    _ role: ButtonRole = .cancel,
    action: @escaping () -> Void = {},
  ) -> some View {
    modifier(
      CloseButtonModifier(
        role: role,
        action: action,
      )
    )
  }
}
