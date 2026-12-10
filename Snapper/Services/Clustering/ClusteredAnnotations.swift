import MapKit
import SwiftUI

struct ClusteredAnnotations<
  Item: Identifiable,
  ClusterContent: View,
  LabelContent: View,
>: MapContent {
  let session: MapClusterSession<Item>

  private let content: (MapCluster<Item>) -> ClusterContent
  private let label: (MapCluster<Item>) -> LabelContent

  init(
    _ session: MapClusterSession<Item>,
    @ViewBuilder content: @escaping (MapCluster<Item>) -> ClusterContent,
    @ViewBuilder label: @escaping (MapCluster<Item>) -> LabelContent,
  ) {
    self.session = session
    self.content = content
    self.label = label
  }

  init(
    _ session: MapClusterSession<Item>,
    @ViewBuilder content: @escaping (MapCluster<Item>) -> ClusterContent,
  ) where LabelContent == EmptyView {
    self.init(
      session,
      content: content,
      label: { _ in
        EmptyView()
      },
    )
  }

  var body: some MapContent {
    ForEach(session.snapshot) { marker in
      let cluster = session.cluster(for: marker)

      Annotation(
        coordinate: marker.anchor.coordinate,
        anchor: .center,
      ) {
        ClusterMarkerMotion(
          marker: marker,
          screenOffset: session.screenOffset,
        ) {
          content(cluster)
        }
      } label: {
        label(cluster)
      }
      .annotationTitles(
        marker.isExiting
          ? .hidden
          : .visible
      )
    }
  }
}
