import SwiftData
import SwiftUI

struct AlbumDetailLifecycle: ViewModifier {
  @Environment(\.previewPlayer) private var player

  @Environment(AlbumDetailViewModel.self) private var vm

  let album: Album

  func body(content: Content) -> some View {
    content
      .task(id: album.persistentModelID) {
        let fetchTracks: @MainActor () async -> Void = {
          await vm.fetchTracks(for: album)
        }
        let fetchSummary: @MainActor () async -> Void = {
          await vm.fetchSummary(for: album)
        }

        async let task1: Void = fetchTracks()
        async let task2: Void = fetchSummary()

        _ = await (task1, task2)
      }
      .onChange(of: album.persistentModelID, initial: true) { _, _ in
        stopPlaying()
      }
      .onDisappear {
        stopPlaying()
      }
  }

  private func stopPlaying() {
    Task {
      await player.stopImmediately()
    }
  }
}

extension View {
  func withAlbumDetailLifecycle(album: Album) -> some View {
    modifier(AlbumDetailLifecycle(album: album))
  }
}
