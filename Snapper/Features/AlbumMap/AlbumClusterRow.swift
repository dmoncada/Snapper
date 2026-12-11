import SwiftUI

struct AlbumClusterRow: View {
  private let snap: Snap
  private let cutoff: Date

  init(
    snap: Snap,
    cutoff: Date = .now.subtracting(.weeks(1)),
  ) {
    self.snap = snap
    self.cutoff = cutoff
  }

  var body: some View {
    HStack(spacing: Spacing.sm) {
      CachedImage(url: snap.album.thumbnailUrl)
        .asThumbnail(outline: .rect)

      VStack(alignment: .leading, spacing: Spacing.xs) {
        VStack(alignment: .leading, spacing: 0) {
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

        HStack(spacing: Spacing.xs) {
          TimelineView(.everyMinute) { _ in
            Text(snap.capturedAt.formatted(for: cutoff))
          }
          .font(Typography.Content.caption)
          .foregroundStyle(.themeSecondary)

          Group {
            if snap.storePlaceId != nil {
              Image(systemName: "storefront")
            }

            if snap.isFavorite {
              Image(systemName: "heart.fill")
            }
          }
          .foregroundStyle(.accent)
          .imageScale(.small)
          .scaleEffect(0.75)
        }
      }

      Spacer()

      Image(systemName: "chevron.right")
        .foregroundStyle(.themeSecondary)
    }
  }
}

extension Date {
  fileprivate func formatted(for cutoff: Date) -> String {
    let label: String
    let calendar: Calendar = .current

    if calendar.isDateInToday(self) {
      label = formatted(Date.RelativeFormatStyle(presentation: .named))
    } else if cutoff < self {
      label = formatted(Date.FormatStyle().month(.abbreviated).day().hour().minute())
    } else {
      label = formatted(date: .omitted, time: .shortened)
    }

    return label.capitalizingFirstLetter()
  }
}

#if DEBUG
import SwiftData

#Preview(traits: .withHistoryContext(kind: .resetDates(to: .now.subtracting(.days(1))))) {
  @Previewable @Query(sort: \Snap.capturedAt, order: .reverse)
  var snaps: [Snap]

  if let snap = snaps.first {
    WithColorSchemes {
      AlbumClusterRow(snap: snap)
        .padding()
        .onAppear {
          snap.isFavorite = true
        }
    }
  } else {
    ProgressView()
  }
}
#endif
