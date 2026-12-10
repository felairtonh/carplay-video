import Foundation

enum MediaSource: String, Codable, Hashable, Sendable {
    case local
    case plex
    case youtube
    case web
}

enum MediaKind: String, Codable, Hashable, Sendable {
    case movie
    case episode
    case clip
    case video
}

struct MediaItem: Identifiable, Hashable, Codable, Sendable {
    var id: String
    var source: MediaSource
    var kind: MediaKind
    var title: String
    var subtitle: String?
    var artworkURL: URL?
    var duration: TimeInterval?
    /// For local, Plex direct, and most web playback. For YouTube IFrame playback the video ID is in `externalID`.
    var streamURL: URL?
    /// Source-specific identifier: YouTube videoId, Plex ratingKey, file UUID.
    var externalID: String?
    /// HTTP headers to apply when playing the stream (e.g. Plex X-Plex-Token).
    var headers: [String: String]

    init(
        id: String,
        source: MediaSource,
        kind: MediaKind = .video,
        title: String,
        subtitle: String? = nil,
        artworkURL: URL? = nil,
        duration: TimeInterval? = nil,
        streamURL: URL? = nil,
        externalID: String? = nil,
        headers: [String: String] = [:]
    ) {
        self.id = id
        self.source = source
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.artworkURL = artworkURL
        self.duration = duration
        self.streamURL = streamURL
        self.externalID = externalID
        self.headers = headers
    }
}
