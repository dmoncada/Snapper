import CoreLocation
import Foundation
import MapKit

extension MKMapItem {
  var stableId: String {
    if let identifier {
      return identifier.rawValue
    }

    let normalizedName = (name ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()

    return [
      normalizedName,
      String((location.coordinate.latitude * 100_000).rounded()),
      String((location.coordinate.longitude * 100_000).rounded()),
    ]
    .joined(separator: "|")
  }

  func matches(placeId: String) -> Bool {
    identifier?.rawValue == placeId || alternateIdentifiers.contains { $0.rawValue == placeId }
  }
}
