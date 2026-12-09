import SwiftUI

struct AlbumClusterAnnotation: View {
  let count: Int
  let action: () -> Void

  private let iconSize: CGFloat = 24
  private let frameSize: CGFloat = 52

  var body: some View {
    Button(action: action) {
      Image(systemName: "music.note.square.stack.fill")
        .resizable()
        .scaledToFit()
        .frame(width: iconSize, height: iconSize)
        .foregroundStyle(.themePrimaryActive)
        .frame(width: frameSize, height: frameSize)
        .background(.themeSurface1)
        .outline(
          .circle,
          lineWidth: 3,
          lineStyle: .themePrimaryActive,
        )
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(Text(.spatialClusterSheetTitle(count: count)))
  }
}
