import SwiftUI

struct YouTubeView: View {
    @State private var urlText = ""
    @State private var activeVideoID: String?
    @State private var error: String?
    @State private var recents: [String] = RecentYouTubeStore.load()

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                inputBar
                if let id = activeVideoID {
                    YouTubeWebView(videoID: id)
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    placeholder
                }
                if !recents.isEmpty {
                    recentList
                }
                Spacer()
            }
            .padding()
            .navigationTitle("YouTube")
        }
    }

    private var inputBar: some View {
        HStack {
            TextField("Paste a YouTube link", text: $urlText)
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .textContentType(.URL)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .onSubmit(play)
            Button("Play", action: play)
                .buttonStyle(.borderedProminent)
                .disabled(urlText.isEmpty)
        }
    }

    @ViewBuilder private var placeholder: some View {
        VStack(spacing: 12) {
            Image(systemName: "play.rectangle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Paste a YouTube link to start playing.")
                .foregroundStyle(.secondary)
            Text("Sign in to YouTube once inside the player to use your Premium account; ad-free playback inside embeds can be inconsistent.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            if let error {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Recent").font(.headline)
            ForEach(recents, id: \.self) { id in
                Button {
                    activeVideoID = id
                } label: {
                    HStack {
                        Image(systemName: "clock")
                        Text("youtube.com/watch?v=\(id)")
                            .font(.callout)
                            .lineLimit(1)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func play() {
        guard let id = YouTubeURL.videoID(from: urlText) else {
            error = "Couldn't read a YouTube video ID from that link."
            return
        }
        error = nil
        activeVideoID = id
        recents = RecentYouTubeStore.add(id)
    }
}

enum RecentYouTubeStore {
    private static let key = "com.felipehunas.CarPlayVideo.recentYouTube"

    static func load() -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    @discardableResult
    static func add(_ id: String) -> [String] {
        var list = load()
        list.removeAll(where: { $0 == id })
        list.insert(id, at: 0)
        if list.count > 20 { list = Array(list.prefix(20)) }
        UserDefaults.standard.set(list, forKey: key)
        return list
    }
}
