import MapKit

struct AlbumMapPin: Identifiable {
  let id: [UUID]
  let snaps: [Snap]
  let coordinate: CLLocationCoordinate2D

  var isCluster: Bool { snaps.count > 1 }
}
