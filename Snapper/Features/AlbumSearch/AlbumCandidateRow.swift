import SwiftUI

struct AlbumCandidateRow: View {
  let album: AlbumSearchResultDto

  init(candidate: AlbumSearchCandidate) {
    album = candidate.response
  }

  var body: some View {
    HStack {
      CachedImage(url: album.thumbnailUrl)
        .asThumbnail(outline: .rect)

      VStack(alignment: .leading, spacing: 0) {
        Text(album.title)
          .font(Typography.Album.heading.level1)
          .foregroundStyle(.themePrimary)

        Text(album.artist.removingDiscogsArtistSuffix())
          .font(Typography.Album.heading.level2)
          .foregroundStyle(.accent)
      }
      .frame(
        maxWidth: .infinity,
        alignment: .leading,
      )
      .lineLimit(1)

      Spacer()

      FlowLayout(alignment: .trailing) {
        if let country = album.countryInfo?.alpha2 {
          Text(country)
            .badgeStyle()
        }

        if let year = album.year, year > 1900 {
          Text(String(year))
            .badgeStyle()
        }

        if let format = album.mediaFormats.first {
          Text(format.resource)
            .badgeStyle()
        }
      }
      .frame(maxWidth: 120)
      .controlSize(.mini)
    }
  }
}

extension AlbumSearchResultDto {
  var mediaFormats: [AlbumFormat] {
    formats.compactMap {
      AlbumFormat(rawValue: $0.lowercased())
    }
  }
}

#if DEBUG
import SwiftData

extension AlbumCandidateRow {
  fileprivate init(response: AlbumSearchResultDto) {
    album = response
  }
}

#Preview(traits: .withSearchContext) {
  @Previewable @Query(sort: \Snap.capturedAt, order: .reverse)
  var snaps: [Snap]

  if let snap = snaps.first {
    WithColorSchemes {
      Button {
        // No-op.
      } label: {
        AlbumCandidateRow(response: .fromModel(snap.album))
      }
      .padding()
    }
  } else {
    ProgressView()
  }
}
#endif
