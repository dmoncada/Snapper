import SwiftData
import SwiftUI
import WidgetKit
import os

struct SnapperWidgetProvider: TimelineProvider {
  private let logger = Logger(
    subsystem: "net.dmoncada.Snapper",
    category: "SnapperWidget",
  )

  func placeholder(in context: Context) -> HistoryEntry {
    HistoryEntry(date: .now, albums: [])
  }

  func getSnapshot(
    in context: Context,
    completion: @escaping (HistoryEntry) -> Void,
  ) {
    Task {
      completion(
        await readHistory(
          displaySize: context.displaySize,
          displayScale: context.environmentVariants.displayScale?.max() ?? 3,
        )
      )
    }
  }

  func getTimeline(
    in context: Context,
    completion: @escaping (Timeline<HistoryEntry>) -> Void,
  ) {
    Task {
      completion(
        Timeline(
          entries: [
            await readHistory(
              displaySize: context.displaySize,
              displayScale: context.environmentVariants.displayScale?.max() ?? 3,
            )
          ],
          policy: .never,
        )
      )
    }
  }

  @MainActor
  private func readHistory(
    displaySize: CGSize,
    displayScale: CGFloat,
  ) async -> HistoryEntry {
    do {
      let container = try SnapperStore.makeContainer()
      let context = ModelContext(container)

      var fetch = FetchDescriptor<Snap>(
        sortBy: [
          SortDescriptor(\Snap.capturedAt, order: .reverse),
          SortDescriptor(\Snap.id),
        ]
      )

      fetch.includePendingChanges = false

      let snaps = try context.fetch(fetch, batchSize: 32)

      var seen = Set<Int>()
      var sources: [HistoryAlbumSource] = []

      let albumLimit = 9

      for snap in snaps {
        let album = snap.album

        guard seen.insert(album.discogsId).inserted else {
          continue
        }

        sources.append(
          HistoryAlbumSource(
            id: snap.id,
            title: album.title,
            imageUrl: album.thumbnailUrl ?? album.coverImageUrl,
          )
        )

        if sources.count == albumLimit {
          break
        }
      }

      logger.debug("Widget read \(sources.count) history albums")

      let layout = HistoryGridLayout(size: displaySize, albumCount: sources.count)
      let tilePixels = layout.tilePixels(displayScale: displayScale)
      var imageData = [Data?](repeating: nil, count: sources.count)

      await withTaskGroup(of: (Int, Data?).self) { group in
        let initialCount = min(3, sources.count)

        for index in 0 ..< initialCount {
          let imageUrl = sources[index].imageUrl

          group.addTask {
            (
              index,
              await HistoryAlbumImageLoader.load(
                from: imageUrl,
                tilePixels: tilePixels,
              ),
            )
          }
        }

        var nextIndex = initialCount

        for await (index, data) in group {
          imageData[index] = data

          if nextIndex < sources.count {
            let imageUrl = sources[nextIndex].imageUrl
            let index = nextIndex

            nextIndex += 1

            group.addTask {
              (
                index,
                await HistoryAlbumImageLoader.load(
                  from: imageUrl,
                  tilePixels: tilePixels,
                ),
              )
            }
          }
        }
      }

      let albums = sources.enumerated()
        .map { index, source in
          HistoryAlbum(
            id: source.id,
            title: source.title,
            imageData: imageData[index],
          )
        }

      return HistoryEntry(
        date: .now,
        albums: albums,
      )
    } catch {
      logger.error("History read failed: \(error.localizedDescription, privacy: .public)")

      return .empty
    }
  }
}
