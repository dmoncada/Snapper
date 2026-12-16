import SwiftData
import SwiftUI

struct AlbumDetailView: View {
  let album: Album

  private let snap: Snap?

  init(album: Album) {
    self.album = album
    snap = nil
  }

  init(snap: Snap) {
    album = snap.album
    self.snap = snap
  }

  var body: some View {
    AlbumDetailScrollView(album: album, snap: snap)
      .withAlbumDetailLifecycle(album: album)
      .withFullBackground()
  }
}

struct AlbumHero: View {
  let url: URL?
  let height: CGFloat

  init(url: URL?, height: CGFloat = 300) {
    self.url = url
    self.height = height
  }

  var body: some View {
    CachedImage(url: url)
      .scaledToFill()
      .frame(minWidth: 0, maxWidth: .infinity)
      .frame(height: height)
      .clipped()
  }
}

struct AlbumHeaderSection: View {
  let album: Album
  let snap: Snap?

  var body: some View {
    VStack(spacing: Spacing.md) {
      HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
        VStack(alignment: .leading, spacing: Spacing.xs) {
          Text(album.title)
            .font(Typography.Album.largeHeading.level1)
            .foregroundStyle(.themePrimary)

          if let name = album.artist?.displayName {
            Text(name)
              .font(Typography.Album.largeHeading.level2)
              .foregroundStyle(.accent)
          }
        }

        Spacer()

        if let snap {
          @Bindable var snap = snap

          Toggle(.toolsFavorite, isOn: $snap.isFavorite)
            .toggleStyle(.favoriteIcon)
            .foregroundStyle(.accent)
        }
      }

      AlbumGenresSection(genres: album.genres)
    }
  }
}

extension Artist {
  var displayName: String {
    let selectedName =
      [name, altName]
      .compactMap { $0 }
      .first { $0.allSatisfy(\.isASCII) }
      ?? name

    return selectedName.removingDiscogsSuffix()
  }
}

extension String {
  nonisolated func removingDiscogsSuffix() -> String {
    let suffix = #/\([0-9]+\)\z/#

    return
      self
      .replacing(suffix, with: "")
      .trimmingCharacters(in: .whitespaces)
  }
}

private struct AlbumGenresSection: View {
  @Environment(\.locale) private var locale

  init(genres: [Genre]) {
    self.genres = genres.compactMap {
      .init(rawValue: $0.name)
    }
  }

  private let genres: [AlbumGenre]

  var body: some View {
    FlowLayout(alignment: .leading, spacing: Spacing.xs) {
      ForEach(genres.sorted(by: \.resource, locale: locale)) { genre in
        Text(genre.resource)
          .badgeStyle()
          .controlSize(.small)
      }
    }
  }
}

struct AlbumDetailSection: View {
  @Environment(\.locale) private var locale

  let album: Album
  let capturedAt: Date?

  var body: some View {
    ThemeSection {
      Section(.Detail.sectionsAboutHeader) {
        if let label = album.labels.first {
          LabeledContent(.Detail.labelsLabel) {
            Text(
              .Detail.labelsSummary(
                label: label.removingDiscogsSuffix(),
                count: album.labels.count - 1,
              )
            )
          }
        }

        if let year = album.year, year > 1900 {
          LabeledContent(.Detail.labelsReleased, value: String(year))
        }

        if let countryCode = album.countryCode, let countryName = album.countryName {
          let country = locale.localizedString(forRegionCode: countryCode)
          LabeledContent(.Detail.labelsCountry, value: country ?? countryName)
        }

        if let capturedAt {
          LabeledContent(.Detail.labelsRecognized) {
            VStack(alignment: .trailing, spacing: Spacing.xs) {
              TimelineView(.everyMinute) { _ in
                Text(capturedAt, format: .relative(presentation: .numeric))
              }
              Text(capturedAt, format: Date.FormatStyle.abbreviated)
            }
          }
        }
      }
      .labeledContentStyle(.withThemeFont(alignment: .firstTextBaseline))
    }
  }
}

extension Date.FormatStyle {
  fileprivate static var abbreviated: Self {
    Self(date: .abbreviated, time: .shortened)
  }
}

struct AlbumTrackSection: View {
  let vm: AlbumDetailViewModel
  let album: Album

  var body: some View {
    ThemeSection {
      switch vm.tracksState {
      case .ready:
        Text(.Detail.stateReady)

      case .loading:
        ProgressView(.Detail.stateLoading)
          .progressViewStyle(.inline)

      case .failed(_):
        RetryView(action: retry)

      case .loaded(let tracks) where tracks.isEmpty:
        RetryView(action: retry)

      case .loaded(let tracks):
        TrackSection(tracks: tracks, musicUrl: album.musicUrl)
      }
    }
  }

  private func retry() {
    Task {
      await vm.fetchTracks(for: album)
    }
  }

  private struct RetryView: View {
    let action: () -> Void

    var body: some View {
      HStack(spacing: Spacing.sm) {
        Text(.Detail.sectionsTracksHeader)
        Button(.toolsRetry, systemImage: "arrow.clockwise", action: action)
          .labelStyle(.badge(appearance: .highlighted))
          .buttonStyle(.plain)
          .controlSize(.small)
      }
    }
  }

  private struct TrackSection: View {
    let tracks: [Track]
    let musicUrl: URL?

    var body: some View {
      Section {
        ForEach(tracks.enumerated(), id: \.element.id) { index, track in
          AlbumTrackRow(track: track, index: index)
        }
      } header: {
        Text(.Detail.sectionsTracksHeader)
      } footer: {
        let anyPreview = tracks.contains { $0.previewUrl != nil }
        if anyPreview {
          AlbumTrackSectionFooter(musicUrl: musicUrl)
        }
      }
      .labeledContentStyle(.withThemeFont)
    }
  }
}

private struct AlbumTrackSectionFooter: View {
  let musicUrl: URL?

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.md) {
      Text(.Detail.sectionsTracksFooter)

      if let musicUrl {
        Link(destination: musicUrl) {
          Image(.appleMusicBadge)
            .resizable()
            .scaledToFit()
            .frame(height: 32)
        }
        .stopPlayerOnUrl()
      }
    }
  }
}

private struct AlbumTrackRow: View {
  @ScaledMetric(relativeTo: .body) private var scaledWidth = 20

  @Environment(\.previewPlayer) private var player

  @State private var interaction = false

  let track: Track
  let index: Int

  var body: some View {
    let isPlaying = track.id == player.preview?.id

    Button {
      interaction.toggle()

      Task {
        isPlaying
          ? await player.stopImmediately()
          : await player.play(track)
      }
    } label: {
      HStack(spacing: Spacing.sm) {
        ProgressView(value: isPlaying ? player.progress : 0)
          .progressViewStyle(.playback(isPlaying: isPlaying))

        Text(verbatim: String(index + 1))
          .frame(width: scaledWidth, alignment: .center)
          .foregroundStyle(.secondary)

        LabeledContent(track.title) {
          if let duration = track.duration {
            Text(
              Duration.milliseconds(duration),
              format: .time(pattern: .minuteSecond),
            )
          } else {
            Text(verbatim: "-")
          }
        }
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .sensoryFeedback(
      .impact(flexibility: .rigid, intensity: 1),
      trigger: interaction,
    )
    .containerValue(\.isActive, isPlaying)
    .animation(.easeInOut, value: isPlaying)
    .disabled(track.previewUrl == nil)
  }
}

extension PreviewPlaying {
  func play(_ track: Track) async {
    if let trackUrl = track.previewUrl {
      await play(
        id: track.id,
        url: trackUrl,
        title: track.title,
      )
    }
  }
}

#if DEBUG
import SwiftData
import SwiftUI

private struct TestAlbumDetailView: View {
  @Query(sort: \Snap.capturedAt, order: .reverse)
  private var snaps: [Snap]

  @State private var selectedIndex = 0

  private var selectedSnap: Snap? {
    if snaps.isEmpty { return nil }
    return snaps[selectedIndex % snaps.count]
  }

  var body: some View {
    Group {
      if let snap = selectedSnap {
        AlbumDetailView(snap: snap)
      } else {
        ProgressView()
      }
    }
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        Button("Prev", systemImage: "chevron.left", action: selectPrev)
          .disabled(snaps.count < 2)
      }

      ToolbarItem(placement: .principal) {
        Text("Album \(selectedIndex + 1) of \(snaps.count)")
      }

      ToolbarItem(placement: .topBarTrailing) {
        Button("Next", systemImage: "chevron.right", action: selectNext)
          .disabled(snaps.count < 2)
      }
    }
  }

  private func selectPrev() {
    if snaps.isEmpty { return }
    selectedIndex = (selectedIndex - 1 + snaps.count) % snaps.count
  }

  private func selectNext() {
    if snaps.isEmpty { return }
    selectedIndex = (selectedIndex + 1) % snaps.count
  }
}

#Preview(traits: .withSearchContext(kind: .live)) {
  NavigationStack {
    TestAlbumDetailView()
      .environment(\.recordStoreLocator, .live)
  }
}
#endif
