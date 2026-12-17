import CoreLocation

extension CLLocationCoordinate2D {
  nonisolated var isValid: Bool {
    CLLocationCoordinate2DIsValid(self)
  }
}
