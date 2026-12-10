import MapKit

nonisolated struct ClusterPoint: Equatable, Sendable {
  static let worldWidth = MKMapSize.world.width
  let x: Double
  let y: Double

  init(x: Double, y: Double) {
    self.x = Self.wrap(x)
    self.y = y
  }

  init(_ coordinate: CLLocationCoordinate2D) {
    let point = MKMapPoint(coordinate)
    self.init(x: point.x, y: point.y)
  }

  var coordinate: CLLocationCoordinate2D {
    MKMapPoint(x: x, y: y).coordinate
  }

  static func horizontalDelta(
    from start: Double,
    to end: Double,
  ) -> Double {
    (end - start).remainder(dividingBy: worldWidth)
  }

  func interpolated(
    to end: Self,
    progress: Double,
  ) -> Self {
    Self(
      x: x + Self.horizontalDelta(from: x, to: end.x) * progress,
      y: y + (end.y - y) * progress,
    )
  }

  private static func wrap(_ x: Double) -> Double {
    let remainder = x.truncatingRemainder(dividingBy: worldWidth)
    return remainder < 0 ? remainder + worldWidth : remainder
  }
}
