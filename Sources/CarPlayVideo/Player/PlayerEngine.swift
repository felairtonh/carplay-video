import AVFoundation
import AVKit
import Combine
import Foundation

/// Single source of truth for video playback.
///
/// Wraps `AVPlayer` with the configuration required for AirPlay video routing on
/// iOS 26.4+ (`allowsExternalPlayback = true`), Picture-in-Picture, and audio
/// background playback through CarPlay.
@MainActor
final class PlayerEngine: ObservableObject {
    enum PlaybackState: Equatable {
        case idle
        case loading
        case playing
        case paused
        case finished
        case failed(String)
    }

    static let shared = PlayerEngine()

    let player = AVPlayer()

    @Published private(set) var state: PlaybackState = .idle
    @Published private(set) var current: MediaItem?
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var isExternalPlaybackActive = false

    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var rateObserver: NSKeyValueObservation?
    private var externalObserver: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?

    private init() {
        configureAudioSession()
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        installObservers()
    }

    // MARK: - Public API

    func play(_ item: MediaItem) {
        guard let url = item.streamURL else {
            state = .failed("No stream URL")
            return
        }
        current = item
        state = .loading

        let asset: AVURLAsset
        if item.headers.isEmpty {
            asset = AVURLAsset(url: url)
        } else {
            asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": item.headers])
        }
        let playerItem = AVPlayerItem(asset: asset)
        player.replaceCurrentItem(with: playerItem)
        attachItemObservers(playerItem)
        player.play()
    }

    func togglePlayPause() {
        if player.timeControlStatus == .playing {
            player.pause()
        } else {
            player.play()
        }
    }

    func pause() { player.pause() }
    func resume() { player.play() }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        current = nil
        state = .idle
        currentTime = 0
        duration = 0
    }

    func seek(to seconds: TimeInterval) {
        let target = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func seek(by delta: TimeInterval) {
        seek(to: max(0, currentTime + delta))
    }

    // MARK: - Setup

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            #if DEBUG
            print("[PlayerEngine] AVAudioSession activation failed: \(error)")
            #endif
        }
    }

    private func installObservers() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            Task { @MainActor in
                self.currentTime = time.seconds.isFinite ? time.seconds : 0
            }
        }

        rateObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                switch player.timeControlStatus {
                case .playing:
                    self.state = .playing
                case .paused:
                    if case .finished = self.state { return }
                    self.state = .paused
                case .waitingToPlayAtSpecifiedRate:
                    self.state = .loading
                @unknown default:
                    break
                }
            }
        }

        externalObserver = player.observe(\.isExternalPlaybackActive, options: [.new, .initial]) { [weak self] player, _ in
            Task { @MainActor in
                self?.isExternalPlaybackActive = player.isExternalPlaybackActive
            }
        }
    }

    private func attachItemObservers(_ item: AVPlayerItem) {
        statusObserver?.invalidate()
        statusObserver = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.duration = item.duration.seconds.isFinite ? item.duration.seconds : 0
                case .failed:
                    let message = item.error?.localizedDescription ?? "Playback failed"
                    self.state = .failed(message)
                case .unknown:
                    break
                @unknown default:
                    break
                }
            }
        }

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.state = .finished
            }
        }
    }

    deinit {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
    }
}
