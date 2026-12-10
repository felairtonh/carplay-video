import Foundation
import UIKit

/// Plex PIN-based OAuth flow.
///
/// Step 1 — `createPin()` POSTs to plex.tv/api/v2/pins to receive a 4-character
/// code. Step 2 — caller opens `authURL(for:)` in Safari so the user signs in
/// and links the device. Step 3 — `poll(pin:)` returns the token once the user
/// approves.
@MainActor
final class PlexAuth: ObservableObject {
    static let shared = PlexAuth()

    @Published private(set) var account: PlexAccount?

    private let keychainKey = "com.felipehunas.CarPlayVideo.plexAccount"

    private init() {
        account = loadAccount()
    }

    // MARK: - Public API

    func signOut() {
        UserDefaults.standard.removeObject(forKey: keychainKey)
        account = nil
    }

    func createPin() async throws -> PlexPin {
        var components = URLComponents(string: "https://plex.tv/api/v2/pins")!
        components.queryItems = [URLQueryItem(name: "strong", value: "true")]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        PlexHeaders.apply(to: &request)
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.assertOK(response)
        do {
            return try JSONDecoder().decode(PlexPin.self, from: data)
        } catch {
            throw PlexError.decoding(error.localizedDescription)
        }
    }

    func authURL(for pin: PlexPin) -> URL {
        var components = URLComponents(string: "https://app.plex.tv/auth")!
        components.fragment = "?clientID=\(PlexHeaders.clientIdentifier)&code=\(pin.code)&context%5Bdevice%5D%5Bproduct%5D=\(PlexHeaders.product)"
        return components.url!
    }

    func pollOnce(pin: PlexPin) async throws -> PlexPin {
        let url = URL(string: "https://plex.tv/api/v2/pins/\(pin.id)")!
        var request = URLRequest(url: url)
        PlexHeaders.apply(to: &request)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw PlexError.http(0) }
        if http.statusCode == 404 { throw PlexError.pinExpired }
        try Self.assertOK(response)
        do {
            return try JSONDecoder().decode(PlexPin.self, from: data)
        } catch {
            throw PlexError.decoding(error.localizedDescription)
        }
    }

    func pollUntilAuthorized(pin: PlexPin, interval: TimeInterval = 2.0, timeout: TimeInterval = 300) async throws -> PlexAccount {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let refreshed = try await pollOnce(pin: pin)
            if let token = refreshed.authToken {
                let account = try await fetchAccount(token: token)
                persist(account: account)
                self.account = account
                return account
            }
            try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
        }
        throw PlexError.pinExpired
    }

    func fetchAccount(token: String) async throws -> PlexAccount {
        let url = URL(string: "https://plex.tv/api/v2/user")!
        var request = URLRequest(url: url)
        PlexHeaders.apply(to: &request, token: token)
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.assertOK(response)
        struct UserResponse: Decodable {
            let id: Int
            let username: String
            let email: String?
        }
        let user: UserResponse
        do {
            user = try JSONDecoder().decode(UserResponse.self, from: data)
        } catch {
            throw PlexError.decoding(error.localizedDescription)
        }
        return PlexAccount(id: user.id, username: user.username, email: user.email, authToken: token)
    }

    // MARK: - Persistence

    private func persist(account: PlexAccount) {
        if let data = try? JSONEncoder().encode(account) {
            UserDefaults.standard.set(data, forKey: keychainKey)
        }
    }

    private func loadAccount() -> PlexAccount? {
        guard let data = UserDefaults.standard.data(forKey: keychainKey) else { return nil }
        return try? JSONDecoder().decode(PlexAccount.self, from: data)
    }

    private static func assertOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw PlexError.http(0) }
        guard (200..<300).contains(http.statusCode) else { throw PlexError.http(http.statusCode) }
    }
}
