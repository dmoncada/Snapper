import CoreLocation
import Foundation
import MapKit

enum RecordStoreLinkPolicy {
  static let searchRadius: Measurement<UnitLength> = .kilometers(5)
  static let candidateLimit = 3

  private static let maximumAccuracy: CLLocationAccuracy = 75
  private static let maximumDistance: CLLocationDistance = 150
  private static let minimumSeparation: CLLocationDistance = 20

  static func eligiblePlaceId(
    among candidates: [MKMapItem],
    near location: CLLocation,
    accuracy: CLLocationAccuracy?,
  ) -> String? {
    guard
      let accuracy,
      (0 ... maximumAccuracy).contains(accuracy),
      let closest = candidates.first,
      let placeId = closest.identifier?.rawValue
    else { return nil }

    let distance = closest.location.distance(from: location)

    guard distance + accuracy <= maximumDistance else {
      return nil
    }

    guard
      let runnerUp = candidates.dropFirst().first,
      runnerUp.location.distance(from: location) - distance > max(minimumSeparation, 2 * accuracy)
    else { return nil }

    return placeId
  }
}
