import Foundation

/// Tracks the videos that the user has imported into the app's Documents
/// directory. The directory itself is the source of truth — `refresh()` rebuilds
/// the in-memory list by scanning it.
@MainActor
final class LocalLibrary: ObservableObject {
    static let shared = LocalLibrary()

    @Published private(set) var items: [MediaItem] = []

    private let supportedExtensions: Set<String> = ["mp4", "mov", "m4v", "mkv"]

    var videosDirectory: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = documents.appendingPathComponent("Videos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private init() {
        refresh()
    }

    func refresh() {
        let url = videosDirectory
        let resourceKeys: [URLResourceKey] = [.nameKey, .fileSizeKey, .contentModificationDateKey]
        guard
            let enumerator = FileManager.default.enumerator(
                at: url,
                includingPropertiesForKeys: resourceKeys,
                options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
            )
        else {
            items = []
            return
        }

        var found: [MediaItem] = []
        for case let fileURL as URL in enumerator {
            guard supportedExtensions.contains(fileURL.pathExtension.lowercased()) else { continue }
            let name = fileURL.deletingPathExtension().lastPathComponent
            let item = MediaItem(
                id: "local:\(fileURL.lastPathComponent)",
                source: .local,
                kind: .video,
                title: name,
                subtitle: fileSizeDescription(fileURL),
                streamURL: fileURL
            )
            found.append(item)
        }
        items = found.sorted(by: { $0.title.localizedCompare($1.title) == .orderedAscending })
    }

    func importFile(at source: URL) throws -> MediaItem {
        let destination = videosDirectory.appendingPathComponent(source.lastPathComponent)
        let resolvedDestination = uniqueDestination(for: destination)
        let needsScopedAccess = source.startAccessingSecurityScopedResource()
        defer {
            if needsScopedAccess {
                source.stopAccessingSecurityScopedResource()
            }
        }
        try FileManager.default.copyItem(at: source, to: resolvedDestination)
        refresh()
        return MediaItem(
            id: "local:\(resolvedDestination.lastPathComponent)",
            source: .local,
            title: resolvedDestination.deletingPathExtension().lastPathComponent,
            subtitle: fileSizeDescription(resolvedDestination),
            streamURL: resolvedDestination
        )
    }

    func delete(_ item: MediaItem) throws {
        guard let url = item.streamURL else { return }
        try FileManager.default.removeItem(at: url)
        refresh()
    }

    private func uniqueDestination(for url: URL) -> URL {
        guard FileManager.default.fileExists(atPath: url.path) else { return url }
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        let parent = url.deletingLastPathComponent()
        var attempt = 2
        while true {
            let candidate = parent.appendingPathComponent("\(base)-\(attempt).\(ext)")
            if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            attempt += 1
        }
    }

    private func fileSizeDescription(_ url: URL) -> String? {
        guard
            let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
            let size = values.fileSize
        else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }
}
