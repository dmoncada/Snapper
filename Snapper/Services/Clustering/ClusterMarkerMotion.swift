import SwiftUI

struct ClusterMarkerMotion<ItemID: Hashable, Content: View>: View {
  let marker: ClusterMarker<ItemID>
  let screenOffset: (ClusterPoint, ClusterPoint) -> CGSize

  @ViewBuilder let content: () -> Content

  var body: some View {
    TimelineView(.animation(paused: marker.motion == nil)) { timeline in
      let presentation = marker.presentation(at: timeline.date)
      content()
        .offset(screenOffset(marker.anchor, presentation.point))
        .opacity(presentation.opacity)
        .allowsHitTesting(!marker.isExiting)
        .accessibilityHidden(marker.isExiting)
    }
  }
}
