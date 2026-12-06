import SwiftUI

struct AdaptiveAlbumDetailView: View {
  let snap: Snap

  var body: some View {
    let album = snap.album

    Group {
      if #available(iOS 27.1, *) {
        HingeAwareView {
          AlbumDetailSplitView(snap: snap)
        } fallback: {
          AlbumDetailScrollView(album: album, snap: snap)
        }
      } else {
        AlbumDetailScrollView(album: album, snap: snap)
      }
    }
    .withAlbumDetailLifecycle(album: album)
    .withFullBackground()
  }
}
