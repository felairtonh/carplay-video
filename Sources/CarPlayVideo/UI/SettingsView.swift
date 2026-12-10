import SwiftUI

struct SettingsView: View {
    @ObservedObject private var plex = PlexAuth.shared
    @ObservedObject private var engine = PlayerEngine.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    if let account = plex.account {
                        LabeledContent("Plex", value: account.username)
                        Button(role: .destructive) { plex.signOut() } label: {
                            Text("Sign out of Plex")
                        }
                    } else {
                        Text("Not signed in to Plex.").foregroundStyle(.secondary)
                    }
                }
                Section("Playback") {
                    LabeledContent("External playback", value: engine.isExternalPlaybackActive ? "Active" : "Idle")
                    LabeledContent("Current source", value: engine.current?.source.rawValue.capitalized ?? "—")
                }
                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0")
                    Link("CarPlay video on iOS 26.4", destination: URL(string: "https://developer.apple.com/carplay/")!)
                }
                Section("Notes") {
                    Text("Video routes to a CarPlay display via AirPlay when both your car and iOS support \"AirPlay video in the car\" — automaker firmware updates are rolling out. Audio routes through CarPlay today.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
