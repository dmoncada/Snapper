import SwiftUI

struct AlbumClusterRow: View {
  let album: Album

  private let size: CGFloat = 48

  var body: some View {
    HStack(spacing: Spacing.sm) {
      CachedImage(url: album.thumbnailUrl)
        .scaledToFill()
        .frame(width: size, height: size)
        .roundedOutline(lineStyle: .clear)

      VStack(alignment: .leading, spacing: Spacing.xs) {
        VStack(alignment: .leading, spacing: 0) {
          Text(album.title)
            .font(Typography.albumRow.title)
            .foregroundStyle(.themePrimary)
            .lineLimit(1)

          if let name = album.artist?.name {
            Text(name)
              .font(Typography.albumRow.artist)
              .foregroundStyle(.accent)
              .lineLimit(1)
          }
        }

        HStack(spacing: Spacing.xs) {
          TimelineView(.everyMinute) { _ in
            if Calendar.current.isDate(album.selectedAt, inSameDayAs: .now) {
              Text(album.selectedAt, format: .relative(presentation: .named))
            } else {
              Text(album.selectedAt, format: .dateTime.hour().minute())
            }
          }
          .font(.gillSans(.caption))
          .foregroundStyle(.themeSecondary)

          if album.isFavorite {
            Image(systemName: "heart.fill")
              .foregroundStyle(.accent)
              .imageScale(.small)
              .scaleEffect(0.75)
          }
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

#Preview(traits: .withSearchContext) {
  @Previewable @Query(sort: \Album.selectedAt, order: .reverse) var albums: [Album]

  if let album = albums.first {
    WithColorSchemes {
      AlbumClusterRow(album: album)
        .padding()
        .onAppear {
          album.isFavorite = true
        }
    }
  } else {
    ProgressView()
  }
}
#endif
