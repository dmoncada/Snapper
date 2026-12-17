import CoreLocation

struct MapClusterItem: Identifiable, Equatable {
  let snap: Snap
  let coordinate: CLLocationCoordinate2D

  var id: UUID { snap.id }

  init?(_ snap: Snap, coordinate: CLLocationCoordinate2D?) {
    guard let coordinate, coordinate.isValid else {
      return nil
    }

    self.snap = snap
    self.coordinate = coordinate
  }

  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.id == rhs.id
      && lhs.coordinate.latitude == rhs.coordinate.latitude
      && lhs.coordinate.longitude == rhs.coordinate.longitude
  }
}

extension MapClusterItem: Locatable {}
