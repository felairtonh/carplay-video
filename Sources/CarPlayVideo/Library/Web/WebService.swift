import Foundation
import SwiftUI

enum WebServiceViewer: String, Codable, Sendable {
    /// SFSafariViewController. Shares cookies with mobile Safari and provides
    /// full FairPlay DRM — recommended for Netflix, Disney+, HBO Max, etc.
    case safari

    /// WKWebView embedded in the app's UI. Customizable, persistent cookies
    /// scoped to the app. Reliable for non-DRM sites (Twitch, Spotify).
    case webkit

    /// Custom IFrame Player API host (YouTube). Honors Premium account.
    case iframe
}

struct WebService: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let url: URL
    let symbol: String
    let tint: Color
    let preferredViewer: WebServiceViewer
    let notes: String?

    init(
        id: String,
        name: String,
        url: URL,
        symbol: String,
        tint: Color,
        preferredViewer: WebServiceViewer,
        notes: String? = nil
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.symbol = symbol
        self.tint = tint
        self.preferredViewer = preferredViewer
        self.notes = notes
    }
}

enum WebServiceCatalog {
    static let all: [WebService] = [
        WebService(
            id: "youtube",
            name: "YouTube",
            url: URL(string: "https://m.youtube.com")!,
            symbol: "play.rectangle.fill",
            tint: .red,
            preferredViewer: .safari,
            notes: "Premium account honored. The YouTube tab also offers an IFrame Player for direct video IDs."
        ),
        WebService(
            id: "twitch",
            name: "Twitch",
            url: URL(string: "https://m.twitch.tv")!,
            symbol: "dot.radiowaves.left.and.right",
            tint: .purple,
            preferredViewer: .webkit,
            notes: "No DRM — WKWebView with AirPlay enabled works fine."
        ),
        WebService(
            id: "prime",
            name: "Prime Video",
            url: URL(string: "https://www.primevideo.com")!,
            symbol: "tv.fill",
            tint: .blue,
            preferredViewer: .safari,
            notes: "DRM-protected. Safari sheet has the best chance — playback support varies by region."
        ),
        WebService(
            id: "hbo",
            name: "HBO Max",
            url: URL(string: "https://play.max.com")!,
            symbol: "play.tv.fill",
            tint: .indigo,
            preferredViewer: .safari,
            notes: "DRM-protected. Many regions block mobile-Safari playback; use AirPlay routing when available."
        ),
        WebService(
            id: "disney",
            name: "Disney+",
            url: URL(string: "https://www.disneyplus.com")!,
            symbol: "sparkles.tv.fill",
            tint: .cyan,
            preferredViewer: .safari,
            notes: "DRM-protected. iPhone Safari is frequently blocked — iPad Safari fares better. Treat this as best-effort."
        ),
        WebService(
            id: "netflix",
            name: "Netflix",
            url: URL(string: "https://www.netflix.com")!,
            symbol: "film.fill",
            tint: .red,
            preferredViewer: .safari,
            notes: "DRM-protected. iPhone Safari shows a 'not supported' banner today — included for parity in case Netflix opens it up."
        ),
        WebService(
            id: "paramount",
            name: "Paramount+",
            url: URL(string: "https://www.paramountplus.com")!,
            symbol: "mountain.2.fill",
            tint: .blue,
            preferredViewer: .safari,
            notes: "DRM-protected. Safari sheet preferred."
        ),
        WebService(
            id: "spotify",
            name: "Spotify",
            url: URL(string: "https://open.spotify.com")!,
            symbol: "music.note",
            tint: .green,
            preferredViewer: .webkit,
            notes: "Web player supports video podcasts that the native app gates. Sign in with your Premium account."
        )
    ]
}
