import SafariServices
import SwiftUI

/// SwiftUI wrapper around `SFSafariViewController`. Uses the system Safari
/// engine, which means full FairPlay DRM, AirPlay route picker via the native
/// HTML5 controls, and shared cookies with mobile Safari (so the user only
/// signs in once per service).
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    var configuration = Configuration.default

    struct Configuration {
        var entersReaderIfAvailable = false
        var barCollapsingEnabled = true
        var dismissButtonStyle: SFSafariViewController.DismissButtonStyle = .close

        static let `default` = Configuration()
    }

    func makeUIViewController(context _: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = configuration.entersReaderIfAvailable
        config.barCollapsingEnabled = configuration.barCollapsingEnabled
        let controller = SFSafariViewController(url: url, configuration: config)
        controller.dismissButtonStyle = configuration.dismissButtonStyle
        return controller
    }

    func updateUIViewController(_: SFSafariViewController, context _: Context) {}
}
