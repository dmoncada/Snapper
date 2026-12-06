import SwiftUI

struct AlbumDetailScrollView: View {
  @Environment(AlbumDetailViewModel.self) private var vm

  let album: Album
  let snap: Snap?

  var body: some View {
    ScrollView {
      VStack(spacing: 0) {
        AlbumHero(url: album.coverImageUrl)
          .stretchable()

        VStack(alignment: .leading, spacing: Spacing.lg) {
          AlbumHeaderSection(album: album, snap: snap)

          if let summary = album.artist?.summary {
            AlbumWikipediaSection(summary, thumbnailUrl: album.artist?.thumbnailUrl)
          }

          if let summary = album.summary {
            AlbumWikipediaSection(summary)
          }

          if let snap, let location = snap.location {
            AlbumLocationSection(snap: snap, location: location)
          }

          AlbumDetailSection(album: album, capturedAt: snap?.capturedAt)

          AlbumTrackSection(vm: vm, musicUrl: album.musicUrl)
        }
        .padding(Padding.xl)
      }
    }
    .ignoresSafeArea(.all, edges: .top)
    .scrollIndicators(.hidden)
  }
}
