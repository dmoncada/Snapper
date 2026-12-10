import MapKit
import SwiftUI

struct ClusterViewportModifier<Item: Identifiable & Equatable>: ViewModifier {
  let session: MapClusterSession<Item>
  let items: [Item]

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  @Namespace private var mapSpace

  @State private var size: CGSize = .zero
  @State private var cameraContext: MapCameraUpdateContext?

  func body(content: Content) -> some View {
    MapReader { proxy in
      content
        .coordinateSpace(.named(mapSpace))
        .onMapCameraChange(frequency: .continuous) { context in
          cameraContext = context
          updateViewport(
            context,
            size: size,
            proxy: proxy,
          )
        }
        .onGeometryChange(for: CGSize.self) { geometry in
          geometry.size
        } action: { newSize in
          size = newSize
          if let cameraContext {
            updateViewport(
              cameraContext,
              size: newSize,
              proxy: proxy,
            )
          }
        }
        .task(id: items) {
          await session.updateItems(items)
        }
    }
  }

  private func updateViewport(
    _ context: MapCameraUpdateContext,
    size: CGSize,
    proxy: MapProxy,
  ) {
    session.updateViewport(
      context,
      size: size,
      proxy: proxy,
      space: mapSpace,
      reduceMotion: reduceMotion,
    )
  }
}

extension View {
  func withClustering<Item: Identifiable & Equatable>(
    _ session: MapClusterSession<Item>,
    items: [Item],
  ) -> some View {
    modifier(
      ClusterViewportModifier(
        session: session,
        items: items,
      )
    )
  }
}
