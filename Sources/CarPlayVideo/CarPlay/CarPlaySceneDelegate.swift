import CarPlay
import Combine
import Foundation

/// CarPlay scene delegate built on the audio-app templates available to
/// `com.apple.developer.carplay-audio` apps. Video routing to the CarPlay
/// display is handled separately by iOS 26.4+ via AirPlay (no template
/// required), but this delegate is what makes the app appear in the CarPlay
/// launcher and provides the Now Playing experience for audio routing.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?
    private var nowPlayingHook: CarPlayNowPlayingHook?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        nowPlayingHook = CarPlayNowPlayingHook(interface: interfaceController)
        interfaceController.setRootTemplate(makeRootTemplate(), animated: false, completion: nil)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
        nowPlayingHook = nil
    }

    // MARK: - Templates

    private func makeRootTemplate() -> CPTabBarTemplate {
        let local = makeLocalLibraryTab()
        let plex = makePlexTab()
        let youtube = makeYouTubeTab()
        return CPTabBarTemplate(templates: [local, plex, youtube])
    }

    private func makeLocalLibraryTab() -> CPListTemplate {
        let items = LocalLibrary.shared.items.map { item in
            CPListItem(text: item.title, detailText: item.subtitle).handlingTap {
                Task { @MainActor in PlayerEngine.shared.play(item) }
                self.pushNowPlaying()
            }
        }
        let section = CPListSection(items: items)
        let template = CPListTemplate(title: "Library", sections: [section])
        template.tabImage = UIImage(systemName: "film")
        template.tabTitle = "Library"
        template.emptyViewTitleVariants = ["No videos"]
        template.emptyViewSubtitleVariants = ["Import videos in the iPhone app to see them here."]
        return template
    }

    private func makePlexTab() -> CPListTemplate {
        let placeholder = CPListItem(text: "Open the iPhone app to sign in to Plex.", detailText: nil)
        let signedIn = PlexAuth.shared.account != nil
        let items: [CPListItem]
        if signedIn, let server = PlexClient.shared.selectedServer {
            items = [
                CPListItem(text: server.name, detailText: server.isLocal ? "Local" : "Remote").handlingTap {
                    self.loadPlexSections(server: server)
                }
            ]
        } else {
            items = [placeholder]
        }
        let template = CPListTemplate(title: "Plex", sections: [CPListSection(items: items)])
        template.tabImage = UIImage(systemName: "server.rack")
        template.tabTitle = "Plex"
        return template
    }

    private func makeYouTubeTab() -> CPListTemplate {
        let recents = RecentYouTubeStore.load()
        let items: [CPListItem] = recents.isEmpty
            ? [CPListItem(text: "Use the iPhone app to add a YouTube link", detailText: nil)]
            : recents.map { id in
                CPListItem(text: id, detailText: "Recent").handlingTap {
                    let item = MediaItem(
                        id: "youtube:\(id)",
                        source: .youtube,
                        title: id,
                        subtitle: "YouTube",
                        externalID: id
                    )
                    // YouTube playback on CarPlay requires the IFrame player in the iPhone app.
                    // Surface the choice in Now Playing so audio routes correctly.
                    Task { @MainActor in PlayerEngine.shared.stop() }
                    NotificationCenter.default.post(name: .carPlayYouTubeRequested, object: item)
                    self.pushNowPlaying()
                }
            }
        let template = CPListTemplate(title: "YouTube", sections: [CPListSection(items: items)])
        template.tabImage = UIImage(systemName: "play.rectangle")
        template.tabTitle = "YouTube"
        return template
    }

    // MARK: - Plex navigation

    private func loadPlexSections(server: PlexServer) {
        Task { @MainActor in
            do {
                let sections = try await PlexClient.shared.sections(on: server)
                let items = sections.map { section in
                    CPListItem(text: section.title, detailText: section.type).handlingTap {
                        self.loadPlexContents(server: server, section: section)
                    }
                }
                let template = CPListTemplate(title: server.name, sections: [CPListSection(items: items)])
                interfaceController?.pushTemplate(template, animated: true, completion: nil)
            } catch {
                presentError(error.localizedDescription)
            }
        }
    }

    private func loadPlexContents(server: PlexServer, section: PlexSection) {
        Task { @MainActor in
            do {
                let metadata = try await PlexClient.shared.contents(of: section, on: server)
                let items = metadata.map { meta in
                    CPListItem(text: meta.title, detailText: meta.grandparentTitle ?? meta.parentTitle).handlingTap {
                        do {
                            let media = try PlexClient.shared.playable(meta)
                            Task { @MainActor in PlayerEngine.shared.play(media) }
                            self.pushNowPlaying()
                        } catch {
                            self.presentError(error.localizedDescription)
                        }
                    }
                }
                let template = CPListTemplate(title: section.title, sections: [CPListSection(items: items)])
                interfaceController?.pushTemplate(template, animated: true, completion: nil)
            } catch {
                presentError(error.localizedDescription)
            }
        }
    }

    private func pushNowPlaying() {
        guard let controller = interfaceController else { return }
        // Avoid pushing duplicates.
        if controller.topTemplate is CPNowPlayingTemplate { return }
        controller.pushTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
    }

    private func presentError(_ message: String) {
        let action = CPAlertAction(title: "OK", style: .cancel) { _ in }
        let alert = CPAlertTemplate(titleVariants: [message], actions: [action])
        interfaceController?.presentTemplate(alert, animated: true, completion: nil)
    }
}

extension Notification.Name {
    static let carPlayYouTubeRequested = Notification.Name("CarPlayYouTubeRequested")
}

private extension CPListItem {
    @discardableResult
    func handlingTap(_ handler: @escaping () -> Void) -> CPListItem {
        self.handler = { _, completion in
            handler()
            completion()
        }
        return self
    }
}

/// Updates the CarPlay Now Playing template with custom buttons as playback
/// progresses. The actual title/artwork comes from MPNowPlayingInfoCenter,
/// which `NowPlayingCenter` keeps current.
@MainActor
final class CarPlayNowPlayingHook {
    private let interface: CPInterfaceController
    private var cancellables: Set<AnyCancellable> = []

    init(interface: CPInterfaceController) {
        self.interface = interface
        configureButtons()
    }

    private func configureButtons() {
        let skipForward = CPNowPlayingImageButton(image: UIImage(systemName: "goforward.30") ?? UIImage()) { _ in
            Task { @MainActor in PlayerEngine.shared.seek(by: 30) }
        }
        let skipBackward = CPNowPlayingImageButton(image: UIImage(systemName: "gobackward.15") ?? UIImage()) { _ in
            Task { @MainActor in PlayerEngine.shared.seek(by: -15) }
        }
        CPNowPlayingTemplate.shared.updateNowPlayingButtons([skipBackward, skipForward])
    }
}
