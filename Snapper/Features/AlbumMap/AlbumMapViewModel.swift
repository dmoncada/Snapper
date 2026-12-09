import MapKit
import Observation

@MainActor
@Observable
final class AlbumMapViewModel {
  private(set) var markers: [AlbumMarker] = []

  @ObservationIgnored private var lastCameraUpdate: ContinuousClock.Instant?

  var nextAnimationEnd: ContinuousClock.Instant? {
    markers.compactMap { $0.motion?.end }.min()
  }

  func updatePins(
    for snaps: [Snap],
    animated: Bool = false,
    duringCameraMovement: Bool = false,
    now: ContinuousClock.Instant = .now,
    pointForCoordinate: (CLLocationCoordinate2D) -> CGPoint?,
  ) {
    if duringCameraMovement,
      let lastCameraUpdate,
      lastCameraUpdate.duration(to: now) < .milliseconds(50)
    {
      return
    }

    lastCameraUpdate = now

    let current = markers.filter { $0.isRetiring == false }
    let previousPins = current.map(\.pin)
    let previousBySnap = pinsBySnap(previousPins)

    let pins = makePins(
      for: snaps,
      previousBySnap: previousBySnap,
      pointForCoordinate: pointForCoordinate,
    )

    guard animated else {
      markers = pins.map { AlbumMarker(pin: $0) }
      return
    }

    guard pins.map(\.id) != previousPins.map(\.id) else {
      return
    }

    let oldMarkers = Dictionary(uniqueKeysWithValues: markers.map { ($0.id, $0) })
    let nextBySnap = pinsBySnap(pins)
    let nextIds = Set(pins.map(\.id))

    let incoming = pins.map { pin in
      if let marker = oldMarkers[pin.id], !marker.isRetiring {
        return marker
      }

      guard let origin = pin.id.lazy.compactMap({ previousBySnap[$0] }).first else {
        return AlbumMarker(pin: pin)
      }

      let offset = offset(from: pin, to: origin, pointForCoordinate: pointForCoordinate)
      let pose = oldMarkers[pin.id]?.pose(at: now) ?? .hidden(at: offset)

      return AlbumMarker(
        pin: pin,
        motion: .init(from: pose, to: .visible, start: now),
      )
    }

    let outgoing = markers.compactMap { marker -> AlbumMarker? in
      if nextIds.contains(marker.id) {
        return nil
      }

      if marker.isRetiring {
        return marker.motion.map { now < $0.end } == true ? marker : nil
      }

      guard let destination = marker.id.lazy.compactMap({ nextBySnap[$0] }).first else {
        return nil
      }

      let offset = offset(
        from: marker.pin,
        to: destination,
        pointForCoordinate: pointForCoordinate,
      )

      return AlbumMarker(
        pin: marker.pin,
        motion: .init(from: marker.pose(at: now), to: .hidden(at: offset), start: now),
        isRetiring: true,
      )
    }

    markers = outgoing + incoming
  }

  func finishAnimations(at now: ContinuousClock.Instant = .now) {
    markers = markers.compactMap { marker in
      guard let motion = marker.motion, now >= motion.end else { return marker }
      return marker.isRetiring ? nil : AlbumMarker(pin: marker.pin)
    }
  }

  private func makePins(
    for snaps: [Snap],
    previousBySnap: [UUID: AlbumMapPin],
    pointForCoordinate: (CLLocationCoordinate2D) -> CGPoint?,
  ) -> [AlbumMapPin] {
    let visible = snaps.compactMap {
      snap -> (snap: Snap, coordinate: CLLocationCoordinate2D, point: CGPoint)? in
      guard
        let coordinate = snap.mapCoordinate,
        let point = pointForCoordinate(coordinate),
        point.x.isFinite, point.y.isFinite
      else { return nil }

      return (snap, coordinate, point)
    }

    var groups: [[Int]] = []

    for index in visible.indices {
      let point = visible[index].point
      let previousPin = previousBySnap[visible[index].snap.id]

      if let groupIndex = groups.firstIndex(where: { group in
        group.contains { member in
          let other = visible[member]
          let otherPreviousPin = previousBySnap[other.snap.id]

          // Separate farther apart than we merge to avoid flicker near the cutoff.
          let separation: CGFloat

          if let previousPin, let otherPreviousPin {
            separation = previousPin.id.first == otherPreviousPin.id.first ? 104 : 88
          } else {
            separation = 96
          }

          return hypot(
            point.x - other.point.x,
            point.y - other.point.y,
          ) < separation
        }
      }) {
        groups[groupIndex].append(index)
      } else {
        groups.append([index])
      }
    }

    return groups.map { indices in
      let members = indices.map { visible[$0] }
      let snaps = members.map(\.snap)
      let latitude = members.map(\.coordinate.latitude).reduce(0, +) / Double(members.count)
      let longitude = members.map(\.coordinate.longitude).reduce(0, +) / Double(members.count)

      return AlbumMapPin(
        id: snaps.map(\.id),
        snaps: snaps,
        coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
      )
    }
  }

  private func pinsBySnap(
    _ pins: [AlbumMapPin]
  ) -> [UUID: AlbumMapPin] {
    var result: [UUID: AlbumMapPin] = [:]
    for pin in pins {
      for id in pin.id {
        result[id] = pin
      }
    }
    return result
  }

  private func offset(
    from pin: AlbumMapPin,
    to other: AlbumMapPin,
    pointForCoordinate: (CLLocationCoordinate2D) -> CGPoint?,
  ) -> CGSize {
    guard
      let from = pointForCoordinate(pin.coordinate),
      let to = pointForCoordinate(other.coordinate),
      from.x.isFinite,
      from.y.isFinite,
      to.x.isFinite,
      to.y.isFinite
    else { return .zero }

    return CGSize(
      width: to.x - from.x,
      height: to.y - from.y,
    )
  }
}
