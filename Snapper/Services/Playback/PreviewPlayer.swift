import AVFoundation
import Logging
import MediaPlayer
import Observation

@MainActor
@Observable
final class PreviewPlayer: PreviewPlaying {
  struct Preview: Equatable {
    let id: UUID
    let url: URL
    let title: String
  }

  init(logger: Logger = .current) {
    self.logger = logger

    AVPlayer.isObservationEnabled = true

    configureRemoteCommands()
  }

  private let logger: Logger

  private(set) var isPlaying = false
  private(set) var preview: Preview?
  private(set) var duration: TimeInterval = 0
  private(set) var currentTime: TimeInterval = 0

  var progress: Double {
    guard duration > 0 else { return 0 }
    return min(max(currentTime / duration, 0), 1)
  }

  private static let fadeDuration: TimeInterval = 1
  private static let playbackTimeout: Duration = .seconds(10)

  @ObservationIgnored private var player: AVPlayer?
  @ObservationIgnored private var playbackId = UUID()
  @ObservationIgnored private var playbackTask: Task<Void, Never>?

  @ObservationIgnored private var statusTask: Task<Void, Never>?
  @ObservationIgnored private var failureTask: Task<Void, Never>?
  @ObservationIgnored private var timeoutTask: Task<Void, Never>?
  @ObservationIgnored private var sessionTask: Task<Void, any Error>?

  @ObservationIgnored private var timeObserver: Any?

  func play(id: UUID, url: URL, title: String?) async {
    teardownPlayback()

    preview = Preview(
      id: id,
      url: url,
      title: title ?? url.deletingPathExtension().lastPathComponent,
    )

    let playbackId = UUID()
    self.playbackId = playbackId
    self.isPlaying = true

    setupTimeout(for: playbackId)

    do {
      try await activateSession(active: true)
    } catch {
      logger.error("Unable to activate session: \(error.localizedDescription)", error: error)
      await stopImmediately()
      return
    }

    guard self.playbackId == playbackId else { return }

    let item = AVPlayerItem(url: url)
    let player = AVPlayer(playerItem: item)
    self.player = player
    player.volume = 0

    observePlayback(of: item, id: playbackId)

    if isPlaying {
      player.play()
    }

    updateNowPlayingInfo()
  }

  func pause() {
    guard preview != nil, isPlaying else { return }

    player?.pause()
    isPlaying = false

    timeoutTask.nullify()
    updateNowPlayingInfo()
  }

  private func resume() {
    if preview == nil || isPlaying { return }

    player?.play()
    isPlaying = true

    setupTimeout(for: playbackId)
    updateNowPlayingInfo()
  }

  func toggle() {
    isPlaying
      ? pause()
      : resume()
  }

  func stopImmediately() async {
    playbackId = UUID()

    teardownPlayback()

    try? await activateSession(active: false)
  }

  private func teardownPlayback() {
    playbackTask.nullify()
    statusTask.nullify()
    failureTask.nullify()
    timeoutTask.nullify()

    if let player, let timeObserver {
      player.removeTimeObserver(timeObserver)
      self.timeObserver = nil
    }

    player?.pause()
    player?.replaceCurrentItem(with: nil)
    player = nil

    isPlaying = false
    preview = nil
    duration = 0
    currentTime = 0

    MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
  }

  private func setupTimeout(for id: UUID) {
    guard timeoutTask == nil else { return }

    timeoutTask = Task { @MainActor [weak self] in
      do {
        try await Task.sleep(for: Self.playbackTimeout)
      } catch {
        return
      }

      guard
        let self,
        self.isPlaying,
        self.playbackId == id,
        Task.isCancelled == false
      else { return }

      self.timeoutTask = nil

      if self.player?.timeControlStatus == .playing {
        return
      }

      logger.warning("Playback timed out for preview with ID: \(id).")
      await stopImmediately()
    }
  }

  //  private func fail(id: UUID, message: String) async {
  //    if playbackId == id, let preview {
  //      logger.info("Preview playback failed for \(preview.title): \(message)")
  //      await stopImmediately()
  //    }
  //  }
  //
  private func configureRemoteCommands() {
    let center = MPRemoteCommandCenter.shared()

    let handler: @Sendable (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus = {
      [weak self] _ in
      Task { @MainActor [weak self] in
        if let self, self.preview != nil {
          await self.stopImmediately()
        }
      }
      return .success
    }

    center.playCommand.isEnabled = false
    center.pauseCommand.addTarget(handler: handler)
    center.togglePlayPauseCommand.addTarget(handler: handler)

    center.nextTrackCommand.isEnabled = false
    center.previousTrackCommand.isEnabled = false
    center.changePlaybackPositionCommand.isEnabled = false
  }

  private func observePlayback(of item: AVPlayerItem, id: UUID) {
    guard let player else { return }

    playbackTask = Task { @MainActor [weak self] in
      for await _ in NotificationCenter.default.notifications(
        named: AVPlayerItem.didPlayToEndTimeNotification,
        object: item,
      ) {
        guard let self, self.playbackId == id else { return }
        await self.stopImmediately()
      }
    }

    failureTask = Task { @MainActor [weak self] in
      for await notification in NotificationCenter.default.notifications(
        named: AVPlayerItem.failedToPlayToEndTimeNotification,
        object: item,
      ) {
        guard
          let self,
          self.playbackId == id,
          let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey]
            as? any Error
        else { return }

        self.logger.error("Playback failed to finish: \(error.localizedDescription)", error: error)
        await self.stopImmediately()
      }
    }

    statusTask = Task { @MainActor [weak self] in
      let statuses = Observations {
        (
          item.status,
          player.status,
          player.timeControlStatus,
        )
      }

      for await (_, _, timeControlStatus) in statuses {
        guard let self, self.playbackId == id else { return }

        if let error = item.getError() ?? player.getError() {
          self.logger.error("Playback failed: \(error.localizedDescription)", error: error)
          await self.stopImmediately()
          return
        }

        if self.isPlaying && timeControlStatus == .waitingToPlayAtSpecifiedRate {
          self.setupTimeout(for: id)
        } else if timeControlStatus == .playing {
          self.timeoutTask.nullify()
        }
      }
    }

    timeObserver = player.addPeriodicTimeObserver(
      forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
      queue: .main,
    ) { [weak self, weak item] time in
      guard let item else { return }

      let current = time.seconds
      let duration = item.duration.seconds

      guard
        current.isFinite,
        duration.isFinite,
        duration > 0
      else { return }

      Task { @MainActor [weak self] in
        guard
          let self,
          self.playbackId == id,
          self.player?.timeControlStatus == .playing
        else { return }

        self.player?.volume = Self.fadeVolume(at: current, duration: duration)
        self.currentTime = current
        self.duration = duration
      }
    }
  }

  private static func fadeVolume(at time: TimeInterval, duration: TimeInterval) -> Float {
    let fadeIn = time / fadeDuration
    let fadeOut = (duration - time) / fadeDuration
    return Float(min(max(min(fadeIn, fadeOut), 0), 1))
  }

  private func updateNowPlayingInfo() {
    guard let preview else { return }
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
      MPNowPlayingInfoPropertyIsLiveStream: false,
      MPMediaItemPropertyTitle: preview.title,
    ]
  }

  private func activateSession(active: Bool) async throws {
    let previous = sessionTask

    // Finish any earlier session change before activating or deactivating again.
    let task = Task {
      _ = await previous?.result

      if active {
        try await Self.activateSession()
      } else {
        await Self.deactivateSession()
      }
    }

    sessionTask = task

    try await task.value
  }

  @concurrent
  private nonisolated static func activateSession() async throws {
    #if os(iOS)
    let session = AVAudioSession.sharedInstance()

    if session.category != .playback {
      try session.setCategory(.playback)
    }

    #if compiler(>=6.4)
    if #available(iOS 27.0, *) {
      try await session.activate()
    } else {
      try session.setActive(true)
    }
    #else
    try session.setActive(true)
    #endif
    #endif
  }

  @concurrent
  private nonisolated static func deactivateSession() async {
    #if os(iOS)
    let session = AVAudioSession.sharedInstance()

    #if compiler(>=6.4)
    if #available(iOS 27.0, *) {
      _ = try? await session.deactivate()
    } else {
      try? session.setActive(false)
    }
    #else
    try? session.setActive(false)
    #endif
    #endif
  }
}

extension Optional where Wrapped == Task<Void, Never> {
  fileprivate mutating func nullify() {
    take()?.cancel()
  }
}

extension AVPlayer {
  func getError() -> Error? {
    status == .failed ? error : nil
  }
}

extension AVPlayerItem {
  func getError() -> Error? {
    status == .failed ? error : nil
  }
}

extension PreviewPlaying where Self == PreviewPlayer {
  static var live: Self {
    Self()
  }
}

#if DEBUG
import SwiftUI

private struct TestPreviewPlayer: View {
  @Environment(\.previewPlayer) private var player

  private struct SampleTrack: Identifiable {
    let id: UUID
    let url: URL
    let title: String
  }

  private static let urls = [
    "https://audio-ssl.itunes.apple.com/itunes-assets/AudioPreview221/v4/b1/37/d2/b137d288-04c0-bdaf-9c93-e895a3931394/mzaf_8273800498014466621.plus.aac.p.m4a",
    "https://audio-ssl.itunes.apple.com/itunes-assets/AudioPreview211/v4/00/2c/2a/002c2a41-d59f-92a6-740a-35641b4e1e48/mzaf_9814325723002930170.plus.aac.p.m4a",
    "https://audio-ssl.itunes.apple.com/itunes-assets/AudioPreview221/v4/76/4a/63/764a63c0-9533-97ce-51a5-31a23b57f2eb/mzaf_3187296926844362175.plus.aac.p.m4a",
  ]

  private let tracks: [SampleTrack] = [
    (Self.urls[0], "Take a Bow"),
    (Self.urls[1], "Starlight"),
    (Self.urls[2], "Supermassive Black Hole"),
  ]
  .compactMap { url, title in
    URL(string: url)
      .map {
        SampleTrack(
          id: UUID(),
          url: $0,
          title: title,
        )
      }
  }

  var body: some View {
    VStack {
      ForEach(tracks) { track in
        let isPlaying = track.id == player.preview?.id

        Button {
          Task {
            isPlaying
              ? await player.stopImmediately()
              : await player.play(id: track.id, url: track.url, title: track.title)
          }
        } label: {
          LabeledContent(track.title) {
            ProgressView(value: isPlaying ? player.progress : 0)
              .progressViewStyle(.playback(isPlaying: isPlaying))
          }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(
          isPlaying
            ? .themeRed
            : .themePrimary
        )
      }
    }
    .padding()
  }
}

#Preview {
  TestPreviewPlayer()
    .environment(\.previewPlayer, .live)
}
#endif
