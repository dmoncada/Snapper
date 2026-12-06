import SwiftUI

struct AlbumClusterRow: View {
  let snap: Snap

  var body: some View {
    HStack(spacing: Spacing.sm) {
      CachedImage(url: snap.album.thumbnailUrl)
        .asThumbnail(outline: .rect)

      VStack(alignment: .leading, spacing: Spacing.xs) {
        VStack(alignment: .leading, spacing: 0) {
          Text(snap.album.title)
            .font(Typography.albumRow.title)
            .foregroundStyle(.themePrimary)

          if let name = snap.album.artist?.name {
            Text(name)
              .font(Typography.albumRow.artist)
              .foregroundStyle(.accent)
          }
        }
        .lineLimit(1)

        HStack(spacing: Spacing.xs) {
          TimelineView(.everyMinute) { _ in
            if Calendar.current.isDate(snap.capturedAt, inSameDayAs: .now) {
              Text(snap.capturedAt, format: .relative(presentation: .named))
            } else {
              Text(snap.capturedAt, format: .dateTime.hour().minute())
            }
          }
          .font(.gillSans(.caption))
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

#if DEBUG
import SwiftData

#Preview(traits: .withHistoryContext) {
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
