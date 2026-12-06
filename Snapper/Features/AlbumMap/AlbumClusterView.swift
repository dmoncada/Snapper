import SwiftUI

struct AlbumClusterView: View {
  init(
    snaps: [Snap],
    onSelect: @escaping (Snap) -> Void,
  ) {
    self.groups = AlbumDateGroup.group(snaps)
    self.onSelect = onSelect
  }

  private let groups: [AlbumDateGroup]
  private let onSelect: (Snap) -> Void

  private let dateCutoff: Date = .now.subtracting(.weeks(1))

  var body: some View {
    ScrollView(.vertical) {
      VStack(alignment: .leading, spacing: Spacing.lg) {
        ForEach(groups) { group in
          ThemeSection {
            Section {
              ForEach(group.snaps) { snap in
                Button {
                  onSelect(snap)
                } label: {
                  AlbumClusterRow(snap: snap)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
              }
            } header: {
              Text(group.formattedDate(cutoff: dateCutoff))
            }
          }
        }
      }
      .padding(Padding.xl)
    }
    .scrollBounceBehavior(.basedOnSize, axes: .vertical)
    .scrollContentBackground(.hidden)
    .scrollIndicators(.hidden)
    .scrollClipDisabled()
  }
}

private struct AlbumDateGroup: Identifiable {
  let date: Date
  let snaps: [Snap]

  var id: Date { date }
}

extension AlbumDateGroup {
  func formattedDate(
    cutoff: Date = .now.subtracting(.weeks(1))
  ) -> String {
    let label: String

    if cutoff < date {
      label = date.formatted(Date.RelativeFormatStyle(allowedFields: [.day], presentation: .named))
    } else {
      label = date.formatted(date: .long, time: .omitted)
    }

    return label.capitalizingFirstLetter()
  }
}

extension String {
  func capitalizingFirstLetter() -> String {
    prefix(1).capitalized + dropFirst()
  }
}

extension AlbumDateGroup {
  static func group(
    _ snaps: [Snap],
    calendar: Calendar = .current,
  ) -> [Self] {
    Dictionary(grouping: snaps) { snap in
      calendar.startOfDay(for: snap.capturedAt)
    }
    .map { date, snaps in
      Self(
        date: date,
        snaps: snaps.sorted {
          $1.capturedAt < $0.capturedAt
        },
      )
    }
    .sorted {
      $1.date < $0.date
    }
  }
}

#if DEBUG
import SwiftData

private struct TestAlbumClusterView: View {
  @Query(sort: \Snap.capturedAt, order: .reverse) var snaps: [Snap]

  var body: some View {
    AlbumClusterView(snaps: snaps) { _ in }
      .task {
        if let snap = snaps.first {
          snap.isFavorite = true
        }
      }
      .task {
        let offsets: [DateOffset] = [
          .hours(1),
          .days(1),
          .days(2),
          .weeks(1),
          .months(1),
        ]

        guard snaps.count >= offsets.count else { return }

        for (snap, offset) in snaps.paired(with: offsets, stride: 2) {
          snap.capturedAt = snap.capturedAt.subtracting(offset)
        }
      }
  }
}

private struct TestAlbumClusterSheet: View {
  @Query(sort: \Snap.capturedAt, order: .reverse) var snaps: [Snap]

  @State private var isPresented = true

  var body: some View {
    Button("Show sheet") {
      isPresented = true
    }
    .buttonStyle(.borderedProminent)
    .sheet(isPresented: $isPresented) {
      NavigationStack {
        AlbumClusterView(snaps: snaps) { _ in }
          .containerBackground(.clear, for: .navigation)
          .navigationBarTitleDisplayMode(.inline)
          .navigationTitle("Albums")
          .withCloseButton()
      }
      .presentationDetents([.medium, .large])
      .withSheetBackgroundMaterial()
    }
  }
}

#Preview("Grouped by date", traits: .withHistoryContext) {
  TestAlbumClusterView()
}
#Preview("With dates reset", traits: .withHistoryContext(kind: .resetDates(to: .now))) {
  TestAlbumClusterView()
}
#Preview("Sheet", traits: .withHistoryContext(kind: .resetDates(to: .now.subtracting(.days(1))))) {
  TestAlbumClusterSheet()
}
#endif
