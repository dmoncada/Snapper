import SwiftUI

struct SheetCloseButton: ViewModifier {
  @Environment(\.dismiss) private var dismiss

  let placement: ToolbarItemPlacement
  let action: () -> Void

  func body(content: Content) -> some View {
    content
      .toolbar {
        ToolbarItem(placement: placement) {
          Button(role: .cancel) {
            dismiss()
            action()
          }
        }
      }
  }
}

extension View {
  func withCloseButton(
    _ placement: ToolbarItemPlacement = .topBarLeading,
    action: @escaping () -> Void = {},
  ) -> some View {
    modifier(
      SheetCloseButton(
        placement: placement,
        action: action,
      )
    )
  }
}
