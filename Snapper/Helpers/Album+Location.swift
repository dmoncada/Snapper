import MapKit
import SwiftUI

extension Snap {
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
