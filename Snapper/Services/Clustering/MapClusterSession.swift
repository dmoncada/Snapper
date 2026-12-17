import MapKit
import SwiftUI

@MainActor
@Observable
final class MapClusterSession<Item: Identifiable> {
  private struct Viewport {
    let rect: MKMapRect
    let scale: Double

    func contains(_ point: ClusterPoint) -> Bool {
      let dx = ClusterPoint.horizontalDelta(from: rect.midX, to: point.x)

      return
        abs(dx) <= rect.width / 2
        && rect.minY <= point.y
        && point.y <= rect.maxY
    }

    func contains(_ other: MKMapRect) -> Bool {
      let dx = ClusterPoint.horizontalDelta(
        from: rect.midX,
        to: other.midX,
      )

      return
        (rect.width >= ClusterPoint.worldWidth || abs(dx) + other.width / 2 <= rect.width / 2)
        && rect.minY <= other.minY
        && other.maxY <= rect.maxY
    }
  }

  private(set) var snapshot: [ClusterMarker<Item.ID>] = []
  private var lookup: [Item.ID: Item] = [:]

  private let coordinate: KeyPath<Item, CLLocationCoordinate2D>
  private let radius: Double

  @ObservationIgnored private var itemIds: [Item.ID] = []
  @ObservationIgnored private var points: [ClusterPoint] = []
  @ObservationIgnored private var hierarchy: ProximityHierarchy?
  @ObservationIgnored private var revision = 0
  @ObservationIgnored private var level: Int?
  @ObservationIgnored private var viewport: Viewport?
  @ObservationIgnored private var coverage: Viewport?
  @ObservationIgnored private var proxy: MapProxy?
  @ObservationIgnored private var space: Namespace.ID?
  @ObservationIgnored private var settleTask: Task<Void, Never>?

  init(
    coordinate: KeyPath<Item, CLLocationCoordinate2D>,
    radius: Double = 48,
  ) {
    self.coordinate = coordinate

    self.radius =
      radius.isFinite
      ? min(128, max(8, radius))
      : 48
  }

  func item(for id: Item.ID) -> Item? {
    lookup[id]
  }

  func cluster(for marker: ClusterMarker<Item.ID>) -> MapCluster<Item> {
    MapCluster(
      id: marker.id,
      coordinate: marker.anchor.coordinate,
      members: marker.members.compactMap { lookup[$0] },
    )
  }

  func updateItems(_ items: [Item]) async {
    var values: [Item.ID: Item] = [:]
    var ids: [Item.ID] = []
    var newPoints: [ClusterPoint] = []

    for item in items {
      let location = item[keyPath: coordinate]

      guard
        location.isValid,
        values[item.id] == nil
      else { continue }

      values[item.id] = item
      ids.append(item.id)
      newPoints.append(ClusterPoint(location))
    }

    if hierarchy != nil, ids == itemIds, newPoints == points {
      lookup = values
      return
    }

    guard
      let next = try? await ProximityHierarchy.build(
        points: newPoints,
        radius: radius,
      ),
      Task.isCancelled == false
    else { return }

    settleTask?.cancel()
    lookup = values
    itemIds = ids
    points = newPoints
    hierarchy = next
    revision += 1
    coverage = nil
    refresh(animate: false)
  }

  func updateViewport(
    _ context: MapCameraUpdateContext,
    size: CGSize,
    proxy: MapProxy,
    space: Namespace.ID,
    reduceMotion: Bool,
  ) {
    let rect = context.rect

    guard
      size.width > 0,
      size.height > 0,
      rect.width.isFinite,
      rect.width > 0,
      rect.height.isFinite,
      rect.height > 0
    else { return }

    self.proxy = proxy
    self.space = space

    let halfSample = min(32, size.width / 4)
    let left = CGPoint(x: size.width / 2 - halfSample, y: size.height / 2)
    let right = CGPoint(x: size.width / 2 + halfSample, y: size.height / 2)
    let scale: Double

    if let leftCoordinate = proxy.convert(left, from: .named(space)),
      let rightCoordinate = proxy.convert(right, from: .named(space))
    {
      let a = ClusterPoint(leftCoordinate)
      let b = ClusterPoint(rightCoordinate)

      let measured =
        hypot(
          ClusterPoint.horizontalDelta(from: a.x, to: b.x),
          b.y - a.y,
        ) / (2 * halfSample)

      scale =
        measured.isFinite && measured > 0
        ? measured
        : rect.width / size.width
    } else {
      scale = rect.width / size.width
    }

    viewport = Viewport(rect: rect, scale: scale)
    refresh(animate: reduceMotion == false)
  }

  func screenOffset(
    from anchor: ClusterPoint,
    to point: ClusterPoint,
  )
    -> CGSize
  {
    guard
      anchor != point,
      let proxy,
      let space,
      let start = proxy.convert(anchor.coordinate, to: .named(space)),
      let end = proxy.convert(point.coordinate, to: .named(space))
    else { return .zero }

    return CGSize(
      width: end.x - start.x,
      height: end.y - start.y,
    )
  }

  private func refresh(animate: Bool) {
    guard let viewport, let hierarchy else {
      return
    }

    let levels = ProximityHierarchy.levels

    let rawLevel = min(
      Double(levels.upperBound),
      max(Double(levels.lowerBound), 2 * log2(viewport.scale)),
    )

    let oldLevel = level
    let nextLevel: Int

    if let oldLevel, abs(rawLevel - Double(oldLevel)) < 0.65 {
      nextLevel = oldLevel
    } else {
      nextLevel = Int(rawLevel.rounded())
    }

    guard oldLevel != nextLevel || coverage?.contains(viewport.rect) != true else {
      return
    }

    level = nextLevel

    let rect = viewport.rect
    let padded = Viewport(
      rect: rect.insetBy(
        dx: -rect.width / 4,
        dy: -rect.height / 4,
      ),
      scale: viewport.scale,
    )

    coverage = padded

    let next = hierarchy[nextLevel]
      .compactMap {
        index -> ClusterMarker<Item.ID>? in
        let node = hierarchy.nodes[index]

        guard
          padded.contains(node.point),
          let first = node.leaves.first
        else { return nil }

        let id: ClusterMarker<Item.ID>.ID =
          node.leaves.count == 1
          ? .item(itemIds[first])
          : .cluster(revision: revision, node: index)

        return ClusterMarker(
          id: id,
          members: node.leaves.map { itemIds[$0] },
          anchor: node.point,
        )
      }

    guard
      animate,
      let oldLevel,
      oldLevel != nextLevel,
      snapshot.isEmpty == false
    else {
      if animate, oldLevel == nextLevel, snapshot.contains(where: { $0.motion != nil }) {
        let previous = Dictionary(
          uniqueKeysWithValues: snapshot.map { ($0.id, $0) }
        )

        snapshot =
          next.map { marker in
            guard
              let existing = previous[marker.id],
              existing.isExiting == false
            else { return marker }

            return existing
          }
          + snapshot.filter(\.isExiting)
      } else {
        settleTask?.cancel()
        snapshot = next
      }
      return
    }

    transition(
      to: next,
      zoomingIn: nextLevel < oldLevel,
    )
  }

  private func transition(to next: [ClusterMarker<Item.ID>], zoomingIn: Bool) {
    let previous = Dictionary(
      uniqueKeysWithValues: snapshot.map { ($0.id, $0) }
    )

    let nextIDs = Set(next.map(\.id))
    let now = Date.now

    var previousByMember: [Item.ID: ClusterMarker<Item.ID>] = [:]
    var nextByMember: [Item.ID: ClusterPoint] = [:]

    for marker in snapshot where marker.isExiting == false {
      for member in marker.members { previousByMember[member] = marker }
    }

    for marker in next {
      for member in marker.members {
        nextByMember[member] = marker.anchor
      }
    }

    let entering = next.map { marker in
      if let existing = previous[marker.id], existing.isExiting == false {
        return existing
      }

      let prior = marker.members.lazy
        .compactMap { previousByMember[$0] }
        .first

      let initial =
        previous[marker.id]?.presentation(at: now)
        ?? (zoomingIn ? prior?.presentation(at: now).point : nil)
        .map { ($0, 0.0) }

      var result = marker

      result.motion = .init(
        start: now,
        from: initial?.point ?? marker.anchor,
        to: marker.anchor,
        startOpacity: initial?.opacity ?? 0,
        endOpacity: 1,
      )

      return result
    }

    let exiting = snapshot.compactMap { marker -> ClusterMarker<Item.ID>? in
      guard nextIDs.contains(marker.id) == false else {
        return nil
      }

      let destination = marker.members.lazy
        .compactMap { nextByMember[$0] }
        .first

      guard let destination else {
        return nil
      }

      let current = marker.presentation(at: now)
      var result = marker

      result.isExiting = true
      result.motion = .init(
        start: now,
        from: current.point,
        to: zoomingIn ? current.point : destination,
        startOpacity: current.opacity,
        endOpacity: 0,
      )

      return result
    }

    snapshot = entering + exiting

    settleTask?.cancel()
    settleTask = Task { [weak self] in
      do {
        try await Task.sleep(
          for: .seconds(ClusterMarker<Item.ID>.Motion.duration)
        )
      } catch {
        return
      }

      guard let self, Task.isCancelled == false else {
        return
      }

      snapshot = snapshot.compactMap { marker in
        if marker.isExiting {
          return nil
        }

        var result = marker
        result.motion = nil
        return result
      }
    }
  }
}

extension MapClusterSession where Item: Locatable {
  convenience init(radius: Double = 48) {
    self.init(coordinate: \.coordinate, radius: radius)
  }
}
