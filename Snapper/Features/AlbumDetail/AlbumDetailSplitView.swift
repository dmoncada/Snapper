import SwiftUI

@available(iOS 27.1, *)
struct AlbumDetailSplitView: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  @Environment(AlbumDetailViewModel.self) private var vm

  let snap: Snap

  var body: some View {
    let album = snap.album
    let albumSummary = album.summary
    let artistSummary = album.artist?.summary
    let animation: Animation? = reduceMotion ? nil : .easeInOut(duration: 0.25)

    ArrangementView {
      ScrollView {
        VStack(spacing: 0) {
          AlbumHero(url: album.coverImageUrl)
            .stretchable()

          VStack(alignment: .leading, spacing: Spacing.lg) {
            AlbumHeaderSection(album: album, snap: snap)

            if let albumSummary {
              AlbumWikipediaSection(albumSummary)
                .transition(.opacity)
            }

            if let artistSummary {
              AlbumWikipediaSection(artistSummary)
                .transition(.opacity)
            }

            if let location = snap.location {
              AlbumLocationSection(snap: snap, location: location)
            }
          }
          .animation(animation, value: artistSummary != nil)
          .animation(animation, value: albumSummary != nil)
          .padding(Padding.xl)
        }
      }
      // 475px is half the width of the iPhone Duo display.
      // See: https://sarunw.com/posts/splitarrangementlayoutratio/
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
