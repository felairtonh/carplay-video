import SwiftUI

struct PlexView: View {
    @StateObject private var auth = PlexAuth.shared
    @StateObject private var client = PlexClient.shared

    var body: some View {
        NavigationStack {
            Group {
                if auth.account == nil {
                    PlexSignInView()
                } else {
                    PlexServerListView()
                }
            }
            .navigationTitle("Plex")
        }
    }
}

private struct PlexSignInView: View {
    @State private var pin: PlexPin?
    @State private var error: String?
    @State private var isWaiting = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "server.rack")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Sign in to Plex")
                .font(.title2.weight(.semibold))
            Text("Generates a 4-character code that you approve on plex.tv.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)

            if let pin {
                Text(pin.code)
                    .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                Button("Open plex.tv to approve") {
                    openURL(PlexAuth.shared.authURL(for: pin))
                }
                .buttonStyle(.borderedProminent)
                if isWaiting {
                    ProgressView("Waiting for approval…")
                }
            } else {
                Button("Generate code") {
                    Task { await startPin() }
                }
                .buttonStyle(.borderedProminent)
            }
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Spacer()
        }
        .padding(.top, 48)
    }

    private func startPin() async {
        do {
            let pin = try await PlexAuth.shared.createPin()
            self.pin = pin
            error = nil
            openURL(PlexAuth.shared.authURL(for: pin))
            isWaiting = true
            _ = try await PlexAuth.shared.pollUntilAuthorized(pin: pin)
            isWaiting = false
        } catch {
            self.error = error.localizedDescription
            isWaiting = false
        }
    }
}

private struct PlexServerListView: View {
    @StateObject private var client = PlexClient.shared
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        List {
            if client.servers.isEmpty {
                Section {
                    Text("No servers discovered yet.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("Servers") {
                    ForEach(client.servers) { server in
                        NavigationLink(value: server) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(server.name).font(.headline)
                                    Text(server.isLocal ? "Local" : "Remote")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if client.selectedServerID == server.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .swipeActions {
                            Button("Select") { client.selectServer(server) }
                        }
                    }
                }
            }
            if let error {
                Section {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationDestination(for: PlexServer.self) { server in
            PlexSectionsView(server: server)
        }
        .refreshable { await refresh() }
        .task { await refresh() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Sign out") { PlexAuth.shared.signOut() }
            }
        }
    }

    private func refresh() async {
        loading = true
        defer { loading = false }
        do {
            try await client.refreshServers()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct PlexSectionsView: View {
    let server: PlexServer

    @StateObject private var client = PlexClient.shared
    @State private var sections: [PlexSection] = []
    @State private var error: String?

    var body: some View {
        List(sections) { section in
            NavigationLink(value: section) {
                Label(section.title, systemImage: icon(for: section.type))
            }
        }
        .navigationTitle(server.name)
        .navigationDestination(for: PlexSection.self) { section in
            PlexSectionContentsView(server: server, section: section)
        }
        .task { await refresh() }
        .refreshable { await refresh() }
        .overlay {
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding()
            }
        }
    }

    private func refresh() async {
        do {
            sections = try await client.sections(on: server)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func icon(for type: String) -> String {
        switch type {
        case "movie": return "film"
        case "show": return "tv"
        case "music": return "music.note"
        case "photo": return "photo"
        default: return "folder"
        }
    }
}

private struct PlexSectionContentsView: View {
    let server: PlexServer
    let section: PlexSection

    @StateObject private var client = PlexClient.shared
    @ObservedObject private var engine = PlayerEngine.shared

    @State private var items: [PlexMetadata] = []
    @State private var error: String?
    @State private var playing: MediaItem?

    var body: some View {
        List(items) { metadata in
            Button { play(metadata) } label: {
                HStack(spacing: 12) {
                    AsyncImage(url: client.artworkURL(forPath: metadata.thumb, on: server)) { phase in
                        switch phase {
                        case let .success(image): image.resizable().scaledToFill()
                        default: Color.gray.opacity(0.2)
                        }
                    }
                    .frame(width: 90, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    VStack(alignment: .leading) {
                        Text(metadata.title).font(.headline)
                        if let subtitle = metadata.grandparentTitle ?? metadata.parentTitle ?? metadata.summary {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .navigationTitle(section.title)
        .task { await refresh() }
        .refreshable { await refresh() }
        .overlay {
            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding()
            }
        }
        .navigationDestination(item: $playing) { item in
            PlayerScreen(engine: engine)
                .onAppear { engine.play(item) }
        }
    }

    private func refresh() async {
        do {
            items = try await client.contents(of: section, on: server)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func play(_ metadata: PlexMetadata) {
        do {
            playing = try client.playable(metadata)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
