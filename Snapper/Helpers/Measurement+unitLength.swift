import Foundation

extension Measurement where UnitType == UnitLength {
  static func meters(_ value: Double) -> Self {
    Self(value: value, unit: .meters)
  }

  static func kilometers(_ value: Double) -> Self {
    Self(value: value, unit: .kilometers)
  }

  static func feet(_ value: Double) -> Self {
    Self(value: value, unit: .feet)
  }

  static func miles(_ value: Double) -> Self {
    Self(value: value, unit: .miles)
  }
}
