import PhotosUI
import SwiftUI

/// SwiftUI wrapper around PHPickerViewController for selecting videos from the
/// system Photo library. PHPicker delivers a sandboxed file URL that the
/// caller must copy out before it expires.
struct PhotosImporter: UIViewControllerRepresentable {
    let onPicked: ([URL]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPicked: onPicked) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .videos
        config.selectionLimit = 0
        config.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_: PHPickerViewController, context _: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPicked: ([URL]) -> Void

        init(onPicked: @escaping ([URL]) -> Void) { self.onPicked = onPicked }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else {
                onPicked([])
                return
            }

            let group = DispatchGroup()
            var collected: [URL] = []
            let lock = NSLock()
            let movieType = UTType.movie.identifier

            for result in results {
                let provider = result.itemProvider
                guard provider.hasItemConformingToTypeIdentifier(movieType) else { continue }
                group.enter()
                provider.loadFileRepresentation(forTypeIdentifier: movieType) { url, _ in
                    defer { group.leave() }
                    guard let url else { return }
                    let cache = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString + "-" + url.lastPathComponent)
                    do {
                        try FileManager.default.copyItem(at: url, to: cache)
                        lock.lock()
                        collected.append(cache)
                        lock.unlock()
                    } catch {
                        #if DEBUG
                        print("[PhotosImporter] copy failed: \(error)")
                        #endif
                    }
                }
            }

            group.notify(queue: .main) {
                self.onPicked(collected)
            }
        }
    }
}
