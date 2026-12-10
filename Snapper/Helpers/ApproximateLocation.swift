import CoreLocation
import Foundation
import MapKit

extension CLLocation {
  var shortName: String? {
    get async throws {
      guard let request = MKReverseGeocodingRequest(location: self) else {
        return nil
      }

      let items = try await request.mapItems

      guard let item = items.first else {
        return nil
      }

      if let place = item.addressRepresentations?.cityWithContext(.short) {
        return place
      }

      if let place = item.address?.shortAddress {
        return place
      }

      return nil
    }
  }
}
