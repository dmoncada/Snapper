import MapKit
import SwiftUI

extension Snap {
  var hasStore: Bool {
    storePlaceId != nil
  }

  var hasLocation: Bool {
    latitude != nil && longitude != nil
  }

  var location: CLLocation? {
    mapCoordinate.map {
      CLLocation(
        latitude: $0.latitude,
        longitude: $0.longitude,
      )
    }
  }

  var locationStatus: AlbumLocationStatus {
    get {
      if let status = AlbumLocationStatus(rawValue: locationStatusRaw) {
        return status
      }

      return location == nil
        ? .unavailable
        : .captured
    }
    set {
      locationStatusRaw = newValue.rawValue
    }
  }
}

extension CLLocation {
  func position(across measurement: Measurement<UnitLength>) -> MapCameraPosition {
    .region(
      MKCoordinateRegion(
        center: coordinate,
        latitudinalMeters: measurement.converted(to: .meters).value,
        longitudinalMeters: measurement.converted(to: .meters).value,
      )
    )
  }
}

extension CLLocationCoordinate2D {
  func offset(
    latitude: Double = 0,
    longitude: Double = 0,
  ) -> CLLocationCoordinate2D {
    CLLocationCoordinate2D(
      latitude: self.latitude + latitude,
      longitude: self.longitude + longitude,
    )
  }
}
