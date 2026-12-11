import SwiftData
import SwiftUI
import WidgetKit

struct AlbumCreationSheet: View {
  //  @AppStorage(.storageKeys.autoLinkNearbyStore)
  //  private var autoLinkStore = true

  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context

  @Environment(AlbumSearchViewModel.self) private var vm
  @Environment(AlbumLocationCaptureCoordinator.self) private var locationCapture

  let albumId: Int
  let onSave: () -> Void

  @State private var alertItem: AlertDestination?
  @State private var draftContext: ModelContext?
  @State private var fetchAlbumSignal = 0

  init(
    albumId: Int,
    onSave: @escaping () -> Void = {},
  ) {
    self.albumId = albumId
    self.onSave = onSave
  }

  var body: some View {
    NavigationStack {
      Group {
        switch vm.fetchState {
        case .ready:
          ProgressView()

        case .loading:
          ProgressView()

        case .loaded(let album):
          if let draftContext {
            AlbumDetailView(album: album)
              .modelContext(draftContext)
          }

        case .failed(let error):
          ThemeContentUnavailableView.error(error) {
            Button(.toolsRetry) {
              fetchAlbumSignal += 1
            }
          }
        }
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(role: .cancel) {
            draftContext?.rollback()
            draftContext = nil
            dismiss()
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          Button(role: .confirm) {
            save()
          }
          .disabled(draftContext == nil || vm.fetchState.entity == nil)
        }
      }
      .withFullBackground()
    }
    .task(id: fetchAlbumSignal) {
      let context = ModelContext(self.context.container)
      context.autosaveEnabled = false
      context.rollback()

      await vm.fetchAlbum(id: albumId, context: context)

      draftContext = context
    }
    .withAlertDestination($alertItem)
    .interactiveDismissDisabled()
  }

  private func save() {
    guard
      let draftContext,
      let draftAlbum = vm.fetchState.entity
    else {
      assert(false, "Album not yet loaded")
      return
    }

    do {
      let snap = Snap(album: draftAlbum)  // , autoLinkStore: autoLinkStore)

      draftContext.insert(snap)

      do {
        try draftContext.save()
      } catch {
        draftContext.rollback()
        throw error
      }

      locationCapture.resumePending(in: context)

      WidgetCenter.shared.reloadAllTimelines()

      onSave()
      dismiss()
    } catch {
      alertItem = .error(error, action: save)
    }
  }
}
