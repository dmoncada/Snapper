import Foundation

extension LocalizedStringResource {
  static func string(_ value: String) -> Self {
    .init(stringLiteral: value)
  }

  static func stringConvertible(_ value: some StringProtocol) -> Self {
    .init(stringLiteral: String(value))
  }
}
