import SwiftUI

struct AlbumClusterAnnotation: View {
  let count: Int
  let action: () -> Void

  private let frameSize: CGFloat = 52

  var body: some View {
    Button(action: action) {
      Text(count, format: .number)
        .frame(width: frameSize, height: frameSize)
        .foregroundStyle(.themePrimaryActive)
        .font(Typography.Content.body)
        .background(.themeSurface1)
        .outline(
          .circle,
          lineWidth: 3,
          lineStyle: .themePrimaryActive,
        )
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
  }
}
