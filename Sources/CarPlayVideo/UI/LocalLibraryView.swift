import SwiftUI

struct LocalLibraryView: View {
    @StateObject private var library = LocalLibrary.shared
    @ObservedObject private var engine = PlayerEngine.shared

    @State private var presentingFilesPicker = false
    @State private var presentingPhotosPicker = false
    @State private var importError: String?
    @State private var playingItem: MediaItem?

    var body: some View {
        NavigationStack {
            Group {
                if library.items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Import from Files…") { presentingFilesPicker = true }
                        Button("Import from Photos…") { presentingPhotosPicker = true }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $presentingFilesPicker) {
                FilesPicker { urls in
                    presentingFilesPicker = false
                    importURLs(urls)
                }
            }
            .sheet(isPresented: $presentingPhotosPicker) {
                PhotosImporter { urls in
                    presentingPhotosPicker = false
                    importURLs(urls)
                }
            }
            .alert("Import failed", isPresented: errorBinding) {
                Button("OK") { importError = nil }
            } message: {
                Text(importError ?? "")
            }
            .navigationDestination(item: $playingItem) { item in
                PlayerScreen(engine: engine)
                    .onAppear { engine.play(item) }
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })
    }

    @ViewBuilder private var emptyState: some View {
        ContentUnavailableView {
            Label("No videos yet", systemImage: "film")
        } description: {
            Text("Use the + button to import videos from Files or Photos.")
        } actions: {
            Button("Import from Files") { presentingFilesPicker = true }
                .buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder private var list: some View {
        List {
            ForEach(library.items) { item in
                Button { playingItem = item } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "film")
                            .font(.title2)
                            .foregroundStyle(.tint)
                        VStack(alignment: .leading) {
                            Text(item.title).font(.headline)
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "play.circle")
                            .foregroundStyle(.tint)
                    }
                }
                .swipeActions {
                    Button(role: .destructive) { delete(item) } label: { Label("Delete", systemImage: "trash") }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func importURLs(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        for url in urls {
            do {
                _ = try library.importFile(at: url)
            } catch {
                importError = error.localizedDescription
            }
        }
    }

    private func delete(_ item: MediaItem) {
        do {
            try library.delete(item)
        } catch {
            importError = error.localizedDescription
        }
    }
}
