import Foundation
import Observation

@Observable
@MainActor
final class AppViewModel {
    enum SessionState: Equatable { case loading, loggedOut, loggedIn(PocketBaseClient.PBUser) }

    var state: SessionState = .loading
    var errorMessage: String?

    private let keychain = KeychainService()
    private let client = PocketBaseClient()
    private var token: String?
    // Expose read-only token for feature use
    var authToken: String? { token }

    init() {}

    func onStart() {
        Task { await restoreSession() }
    }

    func restoreSession() async {
        state = .loading
        errorMessage = nil
        if let stored = keychain.read() {
            do {
                let refreshed = try await client.authRefresh(token: stored)
                try? keychain.save(token: refreshed.token)
                token = refreshed.token
                state = .loggedIn(refreshed.record)
            } catch {
                _ = try? keychain.delete()
                token = nil
                state = .loggedOut
            }
        } else {
            state = .loggedOut
        }
    }

    func login(identity: String, password: String) async {
        state = .loading
        errorMessage = nil
        do {
            let resp = try await client.authWithPassword(identity: identity, password: password)
            try keychain.save(token: resp.token)
            token = resp.token
            state = .loggedIn(resp.record)
        } catch {
            state = .loggedOut
            errorMessage = humanize(error)
        }
    }

    func logout() {
        _ = try? keychain.delete()
        token = nil
        state = .loggedOut
    }

    func refreshIfPossible() async {
        guard case .loggedIn = state, let token else { return }
        do {
            let resp = try await client.authRefresh(token: token)
            try? keychain.save(token: resp.token)
            self.token = resp.token
        } catch {
            logout()
        }
    }

    private func humanize(_ error: Error) -> String {
        if case PocketBaseClient.PBError.http(let code) = error {
            if code == 400 || code == 401 { return "Invalid credentials." }
            return "Server error (\(code))."
        }
        return "Something went wrong. Check your connection."
    }
}
