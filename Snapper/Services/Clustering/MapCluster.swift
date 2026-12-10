import MapKit

struct MapCluster<Item: Identifiable>: Identifiable {
  let id: ClusterMarker<Item.ID>.ID
  let coordinate: CLLocationCoordinate2D
  let members: [Item]

  var count: Int { members.count }
  var isSingle: Bool { count == 1 }
  var isCluster: Bool { count > 1 }

  var singleItem: Item? {
    guard members.count == 1 else { return nil }
    return members.first
  }
}
