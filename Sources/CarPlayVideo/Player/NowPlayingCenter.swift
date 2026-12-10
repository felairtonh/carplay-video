import AVFoundation
import Combine
import MediaPlayer
import UIKit

/// Bridges `PlayerEngine` to `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`
/// so the CarPlay Now Playing template, Control Center, and the lock screen
/// receive media metadata and respond to play / pause / seek commands.
@MainActor
final class NowPlayingCenter {
    static let shared = NowPlayingCenter()

    private let engine = PlayerEngine.shared
    private var cancellables: Set<AnyCancellable> = []

    private init() {}

    func activate() {
        UIApplication.shared.beginReceivingRemoteControlEvents()
        wireRemoteCommands()
        observeEngine()
    }

    private func wireRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.engine.resume() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.engine.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.engine.togglePlayPause() }
            return .success
        }
        center.skipForwardCommand.preferredIntervals = [30]
        center.skipForwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.engine.seek(by: 30) }
            return .success
        }
        center.skipBackwardCommand.preferredIntervals = [15]
        center.skipBackwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.engine.seek(by: -15) }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in self?.engine.seek(to: positionEvent.positionTime) }
            return .success
        }
    }

    private func observeEngine() {
        engine.$current
            .combineLatest(engine.$duration, engine.$currentTime, engine.$state)
            .sink { [weak self] item, duration, time, state in
                Task { @MainActor in
                    self?.publish(item: item, duration: duration, time: time, state: state)
                }
            }
            .store(in: &cancellables)
    }

    private func publish(item: MediaItem?, duration: TimeInterval, time: TimeInterval, state: PlayerEngine.PlaybackState) {
        guard let item else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: item.title,
            MPMediaItemPropertyArtist: item.subtitle ?? "",
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: time,
            MPNowPlayingInfoPropertyPlaybackRate: state == .playing ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.video.rawValue
        ]
        if let artworkURL = item.artworkURL {
            info[MPMediaItemPropertyAssetURL] = artworkURL
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
