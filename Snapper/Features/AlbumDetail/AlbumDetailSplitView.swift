import SwiftUI

@available(iOS 27.1, *)
struct AlbumDetailSplitView: View {
  @Environment(AlbumDetailViewModel.self) private var vm

  let snap: Snap

  var body: some View {
    let album = snap.album

    ArrangementView {
      ScrollView {
        VStack(spacing: 0) {
          AlbumHero(url: album.coverImageUrl)
            .stretchable()

          VStack(alignment: .leading, spacing: Spacing.lg) {
            AlbumHeaderSection(album: album, snap: snap)

            if let summary = album.summary {
              AlbumWikipediaSection(summary)
            }

            if let summary = album.artist?.summary {
              AlbumWikipediaSection(summary)
            }

            if let location = snap.location {
              AlbumLocationSection(snap: snap, location: location)
            }
          }
          .padding(Padding.xl)
        }
      }
      // 475px is half the display; see: https://sarunw.com/posts/splitarrangementlayoutratio/
      .splitArrangementLayoutSize(idealWidth: 475)
      .ignoresSafeArea(.all, edges: .top)
      .scrollIndicators(.hidden)
    } secondary: {
      ScrollView {
        VStack {
          AlbumDetailSection(album: album, capturedAt: snap.capturedAt)

          AlbumTrackSection(vm: vm, musicUrl: album.musicUrl)
        }
        .padding(Padding.xl)
      }
      .scrollIndicators(.hidden)
    }
    .arrangementViewStyle(.split.axes(.horizontal))
  }
}
