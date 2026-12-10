import Foundation

enum PlexError: LocalizedError {
    case http(Int)
    case decoding(String)
    case pinExpired
    case notAuthenticated
    case noPlayableSource

    var errorDescription: String? {
        switch self {
        case let .http(code): return "Plex returned HTTP \(code)."
        case let .decoding(message): return "Could not decode Plex response: \(message)"
        case .pinExpired: return "Sign-in code expired. Try again."
        case .notAuthenticated: return "You are not signed in to Plex."
        case .noPlayableSource: return "This item has no playable source on the current server."
        }
    }
}

struct PlexPin: Decodable, Sendable {
    let id: Int
    let code: String
    let authToken: String?
    let expiresAt: String?
    let clientIdentifier: String?
}

struct PlexAccount: Codable, Sendable, Equatable {
    let id: Int
    let username: String
    let email: String?
    let authToken: String
}

struct PlexServer: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let baseURL: URL
    let accessToken: String
    let isLocal: Bool
}

/// Decoded shape for plex.tv /api/v2/resources
struct PlexResource: Decodable, Sendable {
    let name: String
    let product: String
    let clientIdentifier: String
    let accessToken: String?
    let connections: [Connection]

    struct Connection: Decodable, Sendable {
        let uri: String
        let local: Bool
        let relay: Bool
        let address: String?
        let port: Int?
        let `protocol`: String?
    }
}

struct PlexSection: Identifiable, Decodable, Hashable, Sendable {
    let key: String
    let title: String
    let type: String
    let agent: String?
    let updatedAt: Int?

    var id: String { key }
}

struct PlexMedia: Decodable, Hashable, Sendable {
    let id: Int?
    let parts: [Part]?

    struct Part: Decodable, Hashable, Sendable {
        let id: Int
        let key: String
        let duration: Int?
        let size: Int64?
        let container: String?
        let videoProfile: String?
    }
}

struct PlexMetadata: Identifiable, Decodable, Hashable, Sendable {
    let ratingKey: String
    let key: String
    let title: String
    let type: String
    let summary: String?
    let year: Int?
    let duration: Int?
    let thumb: String?
    let art: String?
    let grandparentTitle: String?
    let parentTitle: String?
    let viewOffset: Int?
    let Media: [PlexMedia]?

    var id: String { ratingKey }
}

struct PlexMediaContainer: Decodable {
    let MediaContainer: Container

    struct Container: Decodable {
        let size: Int?
        let totalSize: Int?
        let Directory: [PlexSection]?
        let Metadata: [PlexMetadata]?
        let identifier: String?
    }
}
