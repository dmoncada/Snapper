import SwiftUI

struct AlertDestination: Identifiable {
  let id = UUID()
  let title: LocalizedStringResource
  let message: LocalizedStringResource
  let primary: AlertButtonModel
  let secondary: AlertButtonModel?

  init(
    title: LocalizedStringResource,
    message: LocalizedStringResource,
    primary: AlertButtonModel,
    secondary: AlertButtonModel? = nil,
  ) {
    self.title = title
    self.message = message
    self.primary = primary
    self.secondary = secondary
  }
}

extension AlertDestination {
  static func ok(
    _ message: LocalizedStringResource,
    title: LocalizedStringResource = "Notice",
    action: @escaping @MainActor () -> Void = {},
  ) -> Self {
    Self(
      title: title,
      message: message,
      primary: .init(title: .toolsConfirm, action: action),
    )
  }

  static func error(
    _ error: Error,
    action: @escaping @MainActor () -> Void = {},
  ) -> Self {
    Self(
      title: .errorTitle,
      message: .init(stringLiteral: error.localizedDescription),
      primary: .init(title: .toolsRetry, action: action),
      secondary: .cancel,
    )
  }
}

#if DEBUG
struct PreviewError: LocalizedError {
  var errorDescription: String? {
    String(
      localized:
        .errorDescriptionSample
    )
  }
}

extension Error where Self == PreviewError {
  static var preview: Self {
    Self()
  }
}

#Preview {
  @Previewable @State var alertItem: AlertDestination?

  VStack {
    Button("Show OK Alert") {
      alertItem = .ok(
        "The album was added to your history.",
        title: "Album created",
      )
    }
    .buttonStyle(.bordered)

    Button("Show Error Alert") {
      alertItem = .error(.preview)
    }
    .buttonStyle(.borderedProminent)
  }
  .withAlertDestination($alertItem)
}

#endif
