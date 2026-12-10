import Foundation
import UIKit

/// Talks to plex.tv (for resource discovery) and the user's Plex Media Server
/// (for libraries and stream URLs).
@MainActor
final class PlexClient: ObservableObject {
    static let shared = PlexClient()

    @Published private(set) var servers: [PlexServer] = []
    @Published private(set) var selectedServerID: String?

    private let selectedServerKey = "com.felipehunas.CarPlayVideo.plexSelectedServer"

    private init() {
        selectedServerID = UserDefaults.standard.string(forKey: selectedServerKey)
    }

    var selectedServer: PlexServer? {
        guard let id = selectedServerID else { return servers.first }
        return servers.first(where: { $0.id == id }) ?? servers.first
    }

    func selectServer(_ server: PlexServer) {
        selectedServerID = server.id
        UserDefaults.standard.set(server.id, forKey: selectedServerKey)
    }

    // MARK: - Discovery

    /// Lists Plex Media Server resources tied to the signed-in account. Picks
    /// the first usable connection (preferring local + HTTPS) for each server.
    func refreshServers() async throws {
        guard let account = PlexAuth.shared.account else { throw PlexError.notAuthenticated }
        var components = URLComponents(string: "https://plex.tv/api/v2/resources")!
        components.queryItems = [
            URLQueryItem(name: "includeHttps", value: "1"),
            URLQueryItem(name: "includeRelay", value: "1")
        ]
        var request = URLRequest(url: components.url!)
        PlexHeaders.apply(to: &request, token: account.authToken)
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.assertOK(response)
        let resources: [PlexResource]
        do {
            resources = try JSONDecoder().decode([PlexResource].self, from: data)
        } catch {
            throw PlexError.decoding(error.localizedDescription)
        }

        let mediaServers = resources.filter { $0.product == "Plex Media Server" }
        let discovered = mediaServers.compactMap { resource -> PlexServer? in
            guard let token = resource.accessToken else { return nil }
            guard let chosen = bestConnection(for: resource) else { return nil }
            guard let url = URL(string: chosen.uri) else { return nil }
            return PlexServer(
                id: resource.clientIdentifier,
                name: resource.name,
                baseURL: url,
                accessToken: token,
                isLocal: chosen.local
            )
        }
        servers = discovered
        if selectedServerID == nil, let first = discovered.first {
            selectServer(first)
        }
    }

    private func bestConnection(for resource: PlexResource) -> PlexResource.Connection? {
        let preferred = resource.connections
            .first(where: { $0.local && $0.protocol == "https" })
            ?? resource.connections.first(where: { $0.local })
            ?? resource.connections.first(where: { $0.protocol == "https" && !$0.relay })
            ?? resource.connections.first(where: { !$0.relay })
            ?? resource.connections.first
        return preferred
    }

    // MARK: - Library browsing

    func sections(on server: PlexServer) async throws -> [PlexSection] {
        let url = server.baseURL.appendingPathComponent("library/sections")
        let container = try await fetchContainer(url: url, token: server.accessToken)
        return container.Directory ?? []
    }

    func contents(of section: PlexSection, on server: PlexServer, pageSize: Int = 100, page: Int = 0) async throws -> [PlexMetadata] {
        var components = URLComponents(
            url: server.baseURL.appendingPathComponent("library/sections/\(section.key)/all"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "X-Plex-Container-Start", value: "\(page * pageSize)"),
            URLQueryItem(name: "X-Plex-Container-Size", value: "\(pageSize)")
        ]
        let container = try await fetchContainer(url: components.url!, token: server.accessToken)
        return container.Metadata ?? []
    }

    func search(_ query: String, on server: PlexServer) async throws -> [PlexMetadata] {
        var components = URLComponents(
            url: server.baseURL.appendingPathComponent("search"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [URLQueryItem(name: "query", value: query)]
        let container = try await fetchContainer(url: components.url!, token: server.accessToken)
        return container.Metadata ?? []
    }

    // MARK: - Stream URL

    /// Returns a direct-play URL for the metadata's first usable part. Falls
    /// back to `nil` if no playable media is attached.
    func directPlayURL(for metadata: PlexMetadata, on server: PlexServer) -> URL? {
        guard let part = metadata.Media?.first?.parts?.first else { return nil }
        var components = URLComponents(
            url: server.baseURL.appendingPathComponent(part.key.trimmingCharacters(in: CharacterSet(charactersIn: "/"))),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [URLQueryItem(name: "X-Plex-Token", value: server.accessToken)]
        return components.url
    }

    func playable(_ metadata: PlexMetadata) throws -> MediaItem {
        guard let server = selectedServer else { throw PlexError.noPlayableSource }
        guard let url = directPlayURL(for: metadata, on: server) else { throw PlexError.noPlayableSource }
        let artwork = artworkURL(forPath: metadata.thumb, on: server)
        return MediaItem(
            id: "plex:\(metadata.ratingKey)",
            source: .plex,
            kind: kind(for: metadata.type),
            title: metadata.title,
            subtitle: metadata.grandparentTitle ?? metadata.parentTitle ?? metadata.summary,
            artworkURL: artwork,
            duration: metadata.duration.map { TimeInterval($0) / 1000.0 },
            streamURL: url,
            externalID: metadata.ratingKey,
            headers: ["X-Plex-Token": server.accessToken]
        )
    }

    func artworkURL(forPath path: String?, on server: PlexServer) -> URL? {
        guard let path else { return nil }
        var components = URLComponents(
            url: server.baseURL.appendingPathComponent("photo/:/transcode"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "width", value: "480"),
            URLQueryItem(name: "height", value: "270"),
            URLQueryItem(name: "url", value: path),
            URLQueryItem(name: "X-Plex-Token", value: server.accessToken)
        ]
        return components.url
    }

    // MARK: - Private

    private func fetchContainer(url: URL, token: String) async throws -> PlexMediaContainer.Container {
        var request = URLRequest(url: url)
        PlexHeaders.apply(to: &request, token: token)
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.assertOK(response)
        do {
            return try JSONDecoder().decode(PlexMediaContainer.self, from: data).MediaContainer
        } catch {
            throw PlexError.decoding(error.localizedDescription)
        }
    }

    private func kind(for type: String) -> MediaKind {
        switch type {
        case "movie": return .movie
        case "episode": return .episode
        case "clip": return .clip
        default: return .video
        }
    }

    private static func assertOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw PlexError.http(0) }
        guard (200..<300).contains(http.statusCode) else { throw PlexError.http(http.statusCode) }
    }
}
