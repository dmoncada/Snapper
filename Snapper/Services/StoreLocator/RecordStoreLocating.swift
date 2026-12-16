import CoreLocation
import Foundation
import MapKit

@MainActor
protocol RecordStoreLocating {
  func resolve(placeId: String) async throws -> MKMapItem?

  func locate(
    near location: CLLocation,
    within radius: Measurement<UnitLength>,
    limit: Int,
  ) async throws -> [MKMapItem]
}

extension RecordStoreLocating {
  func resolve(placeId: String) async throws -> MKMapItem? {
    nil
  }
}

struct NullRecordStoreLocator: RecordStoreLocating {
  func locate(
    near location: CLLocation,
    within radius: Measurement<UnitLength>,
    limit: Int,
  ) async throws -> [MKMapItem] {
    []
  }
}

struct FailRecordStoreLocator: RecordStoreLocating {
  let delay: Duration

  func locate(
    near location: CLLocation,
    within radius: Measurement<UnitLength>,
    limit: Int,
  ) async throws -> [MKMapItem] {
    try? await Task.sleep(for: delay)
    throw URLError(.badURL)
  }
}

extension RecordStoreLocating where Self == NullRecordStoreLocator {
  static var null: Self {
    Self()
  }
}

extension RecordStoreLocating where Self == FailRecordStoreLocator {
  static var fail: Self {
    Self(delay: .seconds(1))
  }
  static func fail(delay: Duration) -> Self {
    Self(delay: delay)
  }
}
