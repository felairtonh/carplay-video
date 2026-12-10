import SwiftUI

/// Launcher grid for streaming services. Each tile opens with the service's
/// preferred viewer (Safari sheet, WKWebView, or the YouTube IFrame).
struct HubView: View {
    @State private var presentedService: WebService?
    @State private var presentedYouTube = false

    @AppStorage("hub.preferredViewerOverride") private var viewerOverrideRaw: String = ""

    private let columns = [GridItem(.adaptive(minimum: 140), spacing: 16)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(WebServiceCatalog.all) { service in
                        ServiceTile(service: service) {
                            present(service)
                        }
                    }
                }
                .padding()
                disclaimer
            }
            .navigationTitle("Hub")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Open links in", selection: $viewerOverrideRaw) {
                            Text("Recommended (per service)").tag("")
                            Text("Always Safari sheet").tag(WebServiceViewer.safari.rawValue)
                            Text("Always WKWebView").tag(WebServiceViewer.webkit.rawValue)
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
            }
            .sheet(item: $presentedService) { service in
                viewer(for: service)
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private func viewer(for service: WebService) -> some View {
        let viewer = resolvedViewer(for: service)
        switch viewer {
        case .safari:
            SafariView(url: service.url)
        case .webkit:
            NavigationStack {
                GenericWebView(url: service.url)
                    .navigationTitle(service.name)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { presentedService = nil }
                        }
                    }
            }
        case .iframe:
            // YouTube has a dedicated tab that already provides the IFrame UX.
            SafariView(url: service.url)
        }
    }

    private func resolvedViewer(for service: WebService) -> WebServiceViewer {
        if let override = WebServiceViewer(rawValue: viewerOverrideRaw) { return override }
        return service.preferredViewer
    }

    private func present(_ service: WebService) {
        presentedService = service
    }

    private var disclaimer: some View {
        VStack(spacing: 6) {
            Label("DRM-protected services may block iPhone-Safari playback.", systemImage: "exclamationmark.shield")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("If a service refuses to play, try toggling Safari sheet vs. WKWebView in the settings menu (top-right). Some services only allow playback in their native iOS app.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

private struct ServiceTile: View {
    let service: WebService
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(service.tint.gradient)
                    Image(systemName: service.symbol)
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(height: 100)
                Text(service.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(badge(for: service.preferredViewer))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.thinMaterial, in: Capsule())
            }
        }
        .buttonStyle(.plain)
    }

    private func badge(for viewer: WebServiceViewer) -> String {
        switch viewer {
        case .safari: return "Safari sheet"
        case .webkit: return "WKWebView"
        case .iframe: return "IFrame"
        }
    }
}
