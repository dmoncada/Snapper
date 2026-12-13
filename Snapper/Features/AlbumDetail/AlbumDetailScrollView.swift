import SwiftUI

struct AlbumDetailScrollView: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  @Environment(AlbumDetailViewModel.self) private var vm

  let album: Album
  let snap: Snap?

  var body: some View {
    let albumSummary = album.summary
    let artistSummary = album.artist?.summary
    let animation: Animation? = reduceMotion ? nil : .easeInOut(duration: 0.25)

    ScrollView {
      VStack(spacing: 0) {
        AlbumHero(url: album.coverImageUrl)
          .stretchable()

        VStack(alignment: .leading, spacing: Spacing.lg) {
          AlbumHeaderSection(album: album, snap: snap)

          if let artistSummary {
            AlbumWikipediaSection(artistSummary, thumbnailUrl: album.artist?.thumbnailUrl)
              .transition(.opacity)
          }

          if let albumSummary {
            AlbumWikipediaSection(albumSummary)
              .transition(.opacity)
          }

          if let snap, let location = snap.location {
            AlbumLocationSection(snap: snap, location: location)
          }

          AlbumDetailSection(album: album, capturedAt: snap?.capturedAt)

          AlbumTrackSection(vm: vm, musicUrl: album.musicUrl)
        }
        .animation(animation, value: artistSummary != nil)
        .animation(animation, value: albumSummary != nil)
        .padding(Padding.xl)
      }
    }
    .ignoresSafeArea(.all, edges: .top)
    .scrollIndicators(.hidden)
  }
}
