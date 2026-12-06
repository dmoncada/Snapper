import CoreLocation
import Foundation

struct RecordStoreCandidate: Sendable, Identifiable {
  let id: String
  let placeId: String?
  let alternatePlaceIds: Set<String>

  let name: String
  let latitude: Double
  let longitude: Double
  let phoneNumber: String?
  let website: URL?
  let address: String?

  func matches(placeId: String) -> Bool {
    self.placeId == placeId || alternatePlaceIds.contains(placeId)
  }

  var coordinate: CLLocationCoordinate2D {
    CLLocationCoordinate2D(
      latitude: latitude,
      longitude: longitude,
    )
  }

  func distance(from location: CLLocation) -> CLLocationDistance {
    CLLocation(
      latitude: latitude,
      longitude: longitude,
    )
    .distance(from: location)
  }
}
