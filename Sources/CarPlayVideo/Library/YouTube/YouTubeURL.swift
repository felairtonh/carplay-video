import Foundation

/// Extracts a YouTube video ID from a URL pasted by the user.
///
/// Supports: youtube.com/watch?v=ID, youtu.be/ID, youtube.com/shorts/ID,
/// youtube.com/embed/ID. Returns `nil` if no ID is found.
enum YouTubeURL {
    static func videoID(from urlString: String) -> String? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        // Allow bare 11-character IDs.
        if trimmed.count == 11, trimmed.range(of: "^[a-zA-Z0-9_-]+$", options: .regularExpression) != nil {
            return trimmed
        }
        guard let url = URL(string: trimmed) else { return nil }
        guard let host = url.host?.lowercased() else { return nil }

        if host.contains("youtu.be") {
            let id = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return validate(id)
        }
        if host.contains("youtube.com") {
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                if let id = components.queryItems?.first(where: { $0.name == "v" })?.value {
                    return validate(id)
                }
            }
            let parts = url.pathComponents
            if let shortsIndex = parts.firstIndex(of: "shorts"), shortsIndex + 1 < parts.count {
                return validate(parts[shortsIndex + 1])
            }
            if let embedIndex = parts.firstIndex(of: "embed"), embedIndex + 1 < parts.count {
                return validate(parts[embedIndex + 1])
            }
        }
        return nil
    }

    private static func validate(_ id: String) -> String? {
        guard id.count == 11, id.range(of: "^[a-zA-Z0-9_-]+$", options: .regularExpression) != nil else { return nil }
        return id
    }
}
