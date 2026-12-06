import CoreLocation
import Foundation

enum RecordStoreLinkPolicy {
  static let searchRadius: Measurement<UnitLength> = .kilometers(5)
  static let candidateLimit = 3

  private static let maximumAccuracy: CLLocationAccuracy = 75
  private static let maximumDistance: CLLocationDistance = 150
  private static let minimumSeparation: CLLocationDistance = 20

  static func eligiblePlaceId(
    among candidates: [RecordStoreCandidate],
    near location: CLLocation,
    accuracy: CLLocationAccuracy?,
  ) -> String? {
    guard
      let accuracy,
      (0 ... maximumAccuracy).contains(accuracy),
      let closest = candidates.first,
      let placeId = closest.placeId
    else { return nil }

    let distance = closest.distance(from: location)

    guard distance + accuracy <= maximumDistance
    else { return nil }

    if let runnerUp = candidates.dropFirst().first,
      runnerUp.distance(from: location) - distance <= max(minimumSeparation, 2 * accuracy)
    {
      return nil
    }

    return placeId
  }
}
