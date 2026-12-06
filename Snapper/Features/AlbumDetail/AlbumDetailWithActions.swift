import SwiftUI

struct AlbumDetailWithActions: View {
  let snap: Snap
  let deleteAction: () -> Void

  @State private var alert: AlertDestination?

  var body: some View {
    @Bindable var snap = snap

    AdaptiveAlbumDetailView(snap: snap)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Menu {
            FavoriteButton(isFavorite: $snap.isFavorite)
            DeleteButton(title: .toolsDeleteHistory) {
              alert = AlertDestination(
                title: .alertsHistoryDeleteTitle(count: 1),
                message: .alertsHistoryDeleteMessage(count: 1),
                primary: .delete { deleteAction() },
                secondary: .cancel,
              )
            }
          } label: {
            Image(systemName: "ellipsis")
          }
        }
      }
      .withAlertDestination($alert)
  }
}

#if DEBUG
import SwiftData

#Preview(traits: .withSampleData) {
  @Previewable @Query var snaps: [Snap]

  if let snap = snaps.first {
    NavigationStack {
      AlbumDetailWithActions(snap: snap) {
        print("Album deleted")
      }
      .environment(AlbumDetailViewModel())
      .environment(\.previewPlayer, .live)
    }
  } else {
    ProgressView()
  }
}
#endif
