import SwiftUI
import WebKit

struct AlbumWikipediaSection: View {
  let url: URL?
  let title: String
  let extract: String
  let thumbnailUrl: URL?

  init(
    url: URL,
    title: String,
    extract: String,
    thumbnailUrl: URL? = nil,
  ) {
    self.url = url
    self.title = title
    self.extract = extract
    self.thumbnailUrl = thumbnailUrl
  }

  init(
    _ info: Summary,
    thumbnailUrl: URL? = nil,
  ) {
    self.url = info.url
    self.title = info.title
    self.extract = info.extract
    self.thumbnailUrl = thumbnailUrl
  }

  @State private var isExpanded = true

  private var attributedExtract: AttributedString {
    guard let attributed = try? AttributedString(markdown: extract) else {
      return AttributedString(extract)
    }

    return attributed
  }

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.sm) {
      DisclosureGroup(isExpanded: $isExpanded) {
        Text(attributedExtract)
          .font(Typography.Content.body)
          .lineLimit(4)
          .padding(12)
      } label: {
        HStack(spacing: Spacing.sm) {
          if let url = thumbnailUrl {
            CachedImage(url: url)
              .asThumbnail(size: 32)
              .clipShape(.circle)
          }

          VStack(alignment: .leading, spacing: 0) {
            Text(title)
              .font(Typography.Section.header.level1)

            Text(.Detail.sectionsWikiCaption)
              .font(Typography.Section.header.level2)
          }
        }
      }
      .disclosureGroupStyle(.theme(.surface1))

      if let url {
        Link(destination: url) {
          Label(.Detail.sectionsWikiLink, systemImage: "arrow.up.right")
            .padding(.leading, 12)
            .font(Typography.Section.footer)
            .foregroundStyle(.themeSecondary)
            .labelStyle(.trailingIcon)
            .imageScale(.small)
        }
        .stopPlayerOnUrl()
      }
    }
  }
}

#if DEBUG
#Preview {
  let url: URL = .applicationDirectory
  let title = "Lorem ipsum"
  let extract =
    "**_Lorem ipsum_** dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum."
  let thumbnailUrl = URL(string: "https://picsum.photos/64/64")

  WithColorSchemes {
    AlbumWikipediaSection(
      url: url,
      title: title,
      extract: extract,
      thumbnailUrl: thumbnailUrl,
    )
    .padding()
  }
}
#endif
