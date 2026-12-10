import Foundation

struct ClusterMarker<ItemID: Hashable>: Identifiable {
  enum ID: Hashable {
    case item(ItemID)
    case cluster(revision: Int, node: Int)
  }

  struct Motion {
    static var duration: TimeInterval { 0.25 }

    let start: Date
    let from: ClusterPoint
    let to: ClusterPoint
    let startOpacity: Double
    let endOpacity: Double
  }

  let id: ID
  let members: [ItemID]
  let anchor: ClusterPoint
  var motion: Motion?
  var isExiting = false

  func presentation(at date: Date) -> (point: ClusterPoint, opacity: Double) {
    guard let motion else {
      return (anchor, 1)
    }

    let linear = min(1, max(0, date.timeIntervalSince(motion.start) / Motion.duration))
    let progress = linear * linear * (3 - 2 * linear)

    return (
      motion.from.interpolated(to: motion.to, progress: progress),
      motion.startOpacity + (motion.endOpacity - motion.startOpacity) * progress,
    )
  }
}
