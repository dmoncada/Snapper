import MapKit

typealias AlbumMarker = AlbumAnnotationViewModel

struct AlbumAnnotationViewModel: Identifiable {
  let pin: AlbumMapPin
  var motion: Motion?
  var isRetiring = false

  var id: AlbumMapPin.ID { pin.id }

  struct Pose {
    var offset: CGSize = .zero
    var opacity: Double = 1
    var scale: CGFloat = 1

    static let visible = Pose()

    static func hidden(at offset: CGSize) -> Pose {
      Pose(offset: offset, opacity: 0, scale: 0.8)
    }
  }

  struct Motion {
    let from: Pose
    let to: Pose

    let start: ContinuousClock.Instant
    var end: ContinuousClock.Instant {
      start.advanced(by: .milliseconds(220))
    }

    func pose(at now: ContinuousClock.Instant) -> Pose {
      let progress = min(max(start.duration(to: now) / start.duration(to: end), 0), 1)
      let eased = progress * progress * (3 - 2 * progress)
      return Pose(
        offset: CGSize(
          width: from.offset.width + (to.offset.width - from.offset.width) * eased,
          height: from.offset.height + (to.offset.height - from.offset.height) * eased,
        ),
        opacity: from.opacity + (to.opacity - from.opacity) * eased,
        scale: from.scale + (to.scale - from.scale) * eased,
      )
    }
  }

  func pose(at now: ContinuousClock.Instant) -> Pose {
    motion?.pose(at: now) ?? .visible
  }
}
