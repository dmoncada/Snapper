import SwiftUI

struct AlbumSelectableCard: View {
  let snap: Snap
  let isSelecting: Bool
  let isSelected: Bool

  var body: some View {
    ZStack {
      ConcentricRectangle(
        uniformTopCorners: .concentric,
        uniformBottomCorners: .fixed(0),
      )
      .fill(
        isSelecting && isSelected
          ? .accent.opacity(0.5)
          : .clear
      )

      VStack(alignment: .leading) {
        AlbumCover(url: snap.album.coverImageUrl)
          .overlay {
            ConcentricRectangle(
              corners: .concentric,
              isUniform: true,
            )
            .stroke(
              .themeSeparatorOpaque,
              lineWidth: LineWidth.sm,
            )
          }
          .overlay {
            Rectangle()
              .fill(
                isSelecting && isSelected
                  ? .accent.opacity(0.125)
                  : .clear
              )
          }
          .overlay(alignment: .topTrailing) {
            SelectionIndicator(
              isSelecting: isSelecting,
              isSelected: isSelected,
            )
            .padding(Padding.sm)
          }
          .overlay(alignment: .bottomTrailing) {
            AlbumMetadata(snap: snap)
              .padding(Padding.sm)
          }

        VStack(alignment: .leading) {
          Text(snap.album.title)
            .font(Typography.Album.heading.level1)
            .foregroundStyle(.themePrimary)

          if let name = snap.album.artist?.displayName {
            Text(name)
              .font(Typography.Album.heading.level2)
              .foregroundStyle(.accent)
          }
        }
        .lineLimit(1)
      }
      .padding(4)
    }
    .containerShape(.rect(cornerRadius: 8))
  }
}

private struct AlbumCover: View {
  let url: URL?

  private let shape = ConcentricRectangle(
    corners: .concentric,
    isUniform: true,
  )

  var body: some View {
    shape
      .fill(.themePlaceholder)
      .frame(maxWidth: .infinity)
      .aspectRatio(1, contentMode: .fit)
      .overlay {
        CachedImage(url: url)
          .aspectRatio(contentMode: .fill)
      }
      .clipShape(shape)
  }
}

private struct AlbumMetadata: View {
  let snap: Snap

  private var iconName: String {
    snap.hasStore
      ? "storefront"
      : "location"
  }

  var body: some View {
    HStack(spacing: Spacing.xs) {
      Image(systemName: "heart.fill")
        .favoriteIconStyle(isFavorite: snap.isFavorite)
        .foregroundStyle(.themeSurface1)
        .opacity(snap.isFavorite ? 1 : 0)

      if snap.hasStore || snap.hasLocation {
        Image(systemName: iconName)
          .symbolVariant(.circle.fill)
          .symbolRenderingMode(.palette)
          .foregroundStyle(
            .themePrimaryActive,
            .themeSurface1,
          )
      }

      TimelineView(.everyMinute) { _ in
        Text(snap.capturedAt, format: .relative(presentation: .numeric, unitsStyle: .narrow))
          .badgeStyle(appearance: .highlighted)
          .controlSize(.mini)
      }
    }
  }
}

private struct SelectionIndicator: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  let isSelecting: Bool
  let isSelected: Bool

  var body: some View {
    let showCheckmark = isSelecting && isSelected

    ZStack {
      if showCheckmark {
        Image(systemName: "checkmark.circle.fill")
          .symbolRenderingMode(.palette)
          .foregroundStyle(
            .themePrimaryInverted,
            .selection,
          )
          .transition(
            AsymmetricTransition(
              insertion: .symbolEffect(
                .drawOn,
                options: .speed(0.75),
              ),
              removal: .opacity,
            )
          )
      } else if isSelecting {
        Image(systemName: "circle")
          .foregroundStyle(.themeSeparator)
          .transition(.opacity)
      }
    }
    .animation(
      reduceMotion
        ? nil
        : showCheckmark
          ? .default
          : .easeOut(duration: 0.25),
      value: showCheckmark,
    )
  }
}

#if DEBUG
import SwiftData

private struct TestSelectableGrid: View {
  @Query(sort: \Snap.album.title) var snaps: [Snap]

  @State private var selection = Set<Snap.ID>()

  var body: some View {
    NavigationStack {
      SelectableGrid(
        snaps,
        selection: $selection,
        isSelecting: true,
        onOpen: { _ in },
      ) { snap, isSelected in
        AlbumSelectableCard(
          snap: snap,
          isSelecting: true,
          isSelected: isSelected,
        )
      }
      .navigationTitle("Albums")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Clear") {
            selection.removeAll()
          }
          .disabled(selection.isEmpty)
        }
      }
      .task {
        let offsets: [DateOffset] = [
          .minutes(1),
          .hours(1),
          .days(1),
          .weeks(1),
          .months(1),
          .years(1),
        ]

        guard snaps.count >= offsets.count else { return }

        for (snap, offset) in snaps.paired(with: offsets) {
          snap.capturedAt = snap.capturedAt.subtracting(offset)
        }
      }
      .withFullBackground()
    }
  }
}

#Preview(traits: .withHistoryContext(kind: .resetDates(to: .now))) {
  TestSelectableGrid()
}
#endif
