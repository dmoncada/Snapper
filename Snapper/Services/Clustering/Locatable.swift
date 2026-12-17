import CoreLocation

protocol Locatable {
  var coordinate: CLLocationCoordinate2D { get }
}
