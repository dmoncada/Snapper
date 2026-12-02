import MapKit
import SwiftUI

extension Album {
  var hasLocation: Bool {
    latitude != nil && longitude != nil
  }

  var location: CLLocation? {
    if let latitude, let longitude {
      return CLLocation(
        latitude: latitude,
        longitude: longitude,
      )
    }

    return nil
  }

  var locationStatus: AlbumLocationStatus {
    get {
      if let raw = locationStatusRaw, let status = AlbumLocationStatus(rawValue: raw) {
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
  var position: MapCameraPosition {
    .region(
      MKCoordinateRegion(
        center: coordinate,
        span: MKCoordinateSpan(
          latitudeDelta: 0.125,
          longitudeDelta: 0.125,
        ),
      )
    )
  }
}
