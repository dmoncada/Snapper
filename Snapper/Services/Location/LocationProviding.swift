import CoreLocation
import SwiftUI

enum LocationAuthorization: Sendable {
  case unknown
  case authorized
  case denied
  case restricted
  case servicesDisabled
}

enum LocationError: Error, Sendable {
  case servicesDisabled
  case permissionDenied
  case permissionRestricted
  case unavailable
  case requestInProgress
}

@MainActor
protocol LocationProviding: AnyObject {
  var authorization: LocationAuthorization { get }

  @discardableResult
  func requestAuthorization() async -> LocationAuthorization

  func getLocation() async throws -> CLLocation
}

@MainActor
final class NullLocationProvider: LocationProviding {
  var authorization: LocationAuthorization { .unknown }

  func requestAuthorization() async -> LocationAuthorization {
    .unknown
  }

  func getLocation() async throws -> CLLocation {
    throw LocationError.unavailable
  }
}

extension CLLocation {
  static let sanFrancisco = CLLocation(
    latitude: 37.7749,
    longitude: -122.4194,
  )
  static let seattle = CLLocation(
    latitude: 47.60378,
    longitude: 122.33077,
  )
  static let newYork = CLLocation(
    latitude: 40.7128,
    longitude: -74.0060,
  )
}

@MainActor
final class StubLocationProvider: LocationProviding {
  let authorization: LocationAuthorization = .authorized

  private let location: CLLocation

  init(location: CLLocation) {
    self.location = location
  }

  func requestAuthorization() async -> LocationAuthorization {
    .authorized
  }

  func getLocation() async throws -> CLLocation {
    location
  }
}

extension LocationProviding where Self == NullLocationProvider {
  static var null: Self {
    Self()
  }
}

extension LocationProviding where Self == StubLocationProvider {
  static func stub(_ location: CLLocation) -> Self {
    Self(location: location)
  }
}
