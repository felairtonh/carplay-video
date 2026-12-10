import SwiftUI

struct ContentView: View {
    @State private var selection: Tab = .hub

    enum Tab: Hashable {
        case hub, library, plex, youtube, settings
    }

    var body: some View {
        TabView(selection: $selection) {
            HubView()
                .tabItem { Label("Hub", systemImage: "square.grid.2x2.fill") }
                .tag(Tab.hub)

            LocalLibraryView()
                .tabItem { Label("Library", systemImage: "film") }
                .tag(Tab.library)

            PlexView()
                .tabItem { Label("Plex", systemImage: "server.rack") }
                .tag(Tab.plex)

            YouTubeView()
                .tabItem { Label("YouTube", systemImage: "play.rectangle") }
                .tag(Tab.youtube)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
                .tag(Tab.settings)
        }
    }
}

#Preview {
    ContentView()
}
