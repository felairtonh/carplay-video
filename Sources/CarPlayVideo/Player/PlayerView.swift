import AVKit
import SwiftUI

/// SwiftUI host for AVPlayerViewController. AVPlayerViewController gives us
/// native PiP, route picker, and skip controls without rebuilding them.
struct PlayerView: UIViewControllerRepresentable {
    @ObservedObject var engine: PlayerEngine

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = engine.player
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.entersFullScreenWhenPlaybackBegins = false
        controller.exitsFullScreenWhenPlaybackEnds = true
        controller.showsPlaybackControls = true
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        if controller.player !== engine.player {
            controller.player = engine.player
        }
    }
}

struct PlayerScreen: View {
    @ObservedObject var engine: PlayerEngine

    var body: some View {
        VStack(spacing: 0) {
            PlayerView(engine: engine)
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .background(Color.black)
            controls
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(engine.current?.title ?? "Player")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private var controls: some View {
        VStack(spacing: 12) {
            if let item = engine.current {
                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                if let subtitle = item.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            HStack(spacing: 24) {
                Button { engine.seek(by: -15) } label: {
                    Image(systemName: "gobackward.15").font(.title2)
                }
                Button { engine.togglePlayPause() } label: {
                    Image(systemName: engine.state == .playing ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                }
                Button { engine.seek(by: 30) } label: {
                    Image(systemName: "goforward.30").font(.title2)
                }
                RoutePicker(tint: .white)
                    .frame(width: 36, height: 36)
            }
            .foregroundStyle(.white)
            if engine.isExternalPlaybackActive {
                Label("Playing on external display", systemImage: "tv")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.black)
    }
}
