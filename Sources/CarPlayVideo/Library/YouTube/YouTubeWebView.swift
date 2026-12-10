import SwiftUI
import WebKit

/// SwiftUI wrapper around a WKWebView that hosts the YouTube IFrame Player API.
///
/// `allowsAirPlayForMediaPlayback = true` is critical — that flag is what
/// surfaces the AirPlay/CarPlay route on the HTML5 video element. Inline
/// playback keeps the player visible inside the SwiftUI hierarchy instead of
/// auto-promoting to fullscreen.
struct YouTubeWebView: UIViewRepresentable {
    let videoID: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsAirPlayForMediaPlayback = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "youtube")
        config.userContentController = controller

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.backgroundColor = .black
        webView.isOpaque = false

        if let htmlURL = Bundle.main.url(forResource: "YouTubePlayer", withExtension: "html") {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
        }
        context.coordinator.webView = webView
        context.coordinator.pendingVideoID = videoID
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.load(videoID: videoID)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        weak var webView: WKWebView?
        var lastLoadedID: String?
        var pendingVideoID: String?
        var isReady = false

        func userContentMessage(event: String, payload: [String: Any]) {
            // Hook for future use (state changes, errors).
            #if DEBUG
            print("[YouTube] event=\(event) payload=\(payload)")
            #endif
        }

        func userContentController(_: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any], let event = body["event"] as? String else { return }
            if event == "ready" {
                isReady = true
                if let pending = pendingVideoID {
                    load(videoID: pending)
                }
            }
            userContentMessage(event: event, payload: body)
        }

        func load(videoID: String) {
            pendingVideoID = videoID
            guard isReady, lastLoadedID != videoID, let webView else { return }
            lastLoadedID = videoID
            webView.evaluateJavaScript("loadVideo('\(videoID)');", completionHandler: nil)
        }
    }
}
