import SwiftData
import SwiftUI

// Taken from: https://livsycode.com/swiftui/swiftdata-dynamic-query-and-fetchdescriptor/
struct DynamicQueryView<Element: PersistentModel, Content: View>: View {
  private let descriptor: FetchDescriptor<Element>
  private let content: ([Element]) -> Content

  @Query private var items: [Element]

  init(
    _ descriptor: FetchDescriptor<Element>,
    @ViewBuilder content: @escaping ([Element]) -> Content,
  ) {
    self.descriptor = descriptor
    self.content = content

    _items = Query(descriptor, animation: .easeInOut(duration: 0.25))
  }

  var body: some View {
    content(items)
  }
}

#if DEBUG
private struct TestDynamicQueryView: View {
  var descriptor: FetchDescriptor<Album> {
    let fetch = #Predicate<Album> { _ in true }
    let sort = SortDescriptor<Album>(\.title, order: .forward)
    return FetchDescriptor(predicate: fetch, sortBy: [sort])
  }

  var body: some View {
    DynamicQueryView(descriptor) { items in
      let albums = Dictionary(grouping: items) {
        $0.artist?.name ?? "Unknown"
      }

      List {
        ForEach(albums.keys.sorted(), id: \.self) { artist in
          Section(artist) {
            ForEach(albums[artist] ?? []) { album in
              Text(album.title)
                .lineLimit(1)
            }
          }
        }
      }
    }
  }
}

#Preview(traits: .withSampleData) {
  TestDynamicQueryView()
}

#if os(iOS)
@available(iOS 27.0, *)
private struct SectionedResultsPreview: View {
  @Query(sort: \Album.title, sectionBy: \Album.countryName)
  private var results: SectionedResults<Album, String>

  var body: some View {
    List {
      ForEach(results) { country in
        Section(country.title) {
          ForEach(country) { album in
            Text(album.title)
              .lineLimit(1)
          }
        }
      }
    }
  }
}

@available(iOS 27.0, *)
#Preview("Grouped by country", traits: .withSampleData) {
  SectionedResultsPreview()
}
#endif
#endif
