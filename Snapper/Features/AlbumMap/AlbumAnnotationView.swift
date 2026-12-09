import SwiftUI

struct AlbumAnnotationView: View {
  enum Target {
    case single(AlbumMapPin)
    case cluster(AlbumMapPin)
  }

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  let marker: AlbumMarker
  let onSelect: (Target) -> Void

  var body: some View {
    TimelineView(.animation(paused: marker.motion == nil)) { _ in
      let pose = marker.pose(at: .now)

      Group {
        if marker.pin.isCluster {
          AlbumClusterAnnotation(count: marker.pin.snaps.count) {
            onSelect(.cluster(marker.pin))
          }
        } else if let snap = marker.pin.snaps.first {
          let url = snap.album.thumbnailUrl ?? snap.album.coverImageUrl

          AlbumSingleAnnotation(title: snap.album.title, thumbnailUrl: url) {
            onSelect(.single(marker.pin))
          }
        }
      }
      .scaleEffect(reduceMotion ? 1 : pose.scale)
      .offset(reduceMotion ? .zero : pose.offset)
      .opacity(pose.opacity)
      .allowsHitTesting(!marker.isRetiring)
      .accessibilityHidden(marker.isRetiring)
    }
  }
}
