import Foundation
import UIKit

/// Standard headers Plex expects on every request. The client identifier
/// persists across launches so plex.tv tracks this install consistently.
enum PlexHeaders {
    static let product = "CarPlayVideo"
    static let version = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0.1.0"
    static let platform = "iOS"

    static var clientIdentifier: String {
        let defaultsKey = "com.felipehunas.CarPlayVideo.plexClientIdentifier"
        if let stored = UserDefaults.standard.string(forKey: defaultsKey) { return stored }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: defaultsKey)
        return new
    }

    @MainActor
    static var deviceName: String {
        UIDevice.current.name
    }

    @MainActor
    static var platformVersion: String {
        UIDevice.current.systemVersion
    }

    @MainActor
    static func apply(to request: inout URLRequest, token: String? = nil) {
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(product, forHTTPHeaderField: "X-Plex-Product")
        request.setValue(version, forHTTPHeaderField: "X-Plex-Version")
        request.setValue(clientIdentifier, forHTTPHeaderField: "X-Plex-Client-Identifier")
        request.setValue(platform, forHTTPHeaderField: "X-Plex-Platform")
        request.setValue(platformVersion, forHTTPHeaderField: "X-Plex-Platform-Version")
        request.setValue(UIDevice.current.model, forHTTPHeaderField: "X-Plex-Device")
        request.setValue(deviceName, forHTTPHeaderField: "X-Plex-Device-Name")
        if let token {
            request.setValue(token, forHTTPHeaderField: "X-Plex-Token")
        }
    }
}
