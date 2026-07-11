import Foundation
import Observation

/// Owns the signed-in user and token lifecycle: keychain persistence,
/// single-flight refresh, and sign-out (voluntary or forced by a 401).
@MainActor
@Observable
final class AuthSession {
    private(set) var user: User?
    /// The most recent auth failure, surfaced by LoginView.
    var lastError: APIError?

    /// Set by the composition root after the client is built (the live client
    /// itself needs this session's tokenProvider, so construction is two-step).
    @ObservationIgnored var client: (any APIClient)?
    /// Runs on every sign-out; the composition root uses it to wipe the cache.
    @ObservationIgnored var onSignOut: (@Sendable () async -> Void)?

    private var tokens: TokenPair?
    private var refreshTask: Task<TokenPair, Error>?
    private let keychain: KeychainStore
    private let now: @Sendable () -> Date

    private enum Key {
        static let tokens = "tokens"
        static let user = "user"
    }

    init(keychain: KeychainStore, now: @escaping @Sendable () -> Date = { Date() }) {
        self.keychain = keychain
        self.now = now
        tokens = keychain.load(TokenPair.self, key: Key.tokens)
        user = keychain.load(User.self, key: Key.user)
    }

    // MARK: - Sign in / out

    func signIn(email: String, password: String) async {
        guard let client else { return }
        lastError = nil
        do {
            let result = try await client.signIn(email: email, password: password)
            tokens = result.tokens
            user = result.user
            try? keychain.save(result.tokens, key: Key.tokens)
            try? keychain.save(result.user, key: Key.user)
        } catch let error as APIError {
            lastError = error
        } catch {
            lastError = .transport(error.localizedDescription)
        }
    }

    func signOut() async {
        try? await client?.revoke()
        await clearLocal()
    }

    /// Sign-out without hitting the server; used when the server already
    /// rejected our credentials.
    func forceSignOut() async {
        await clearLocal()
    }

    private func clearLocal() async {
        tokens = nil
        user = nil
        refreshTask = nil
        keychain.delete(key: Key.tokens)
        keychain.delete(key: Key.user)
        await onSignOut?()
    }

    // MARK: - Token access

    /// Returns a valid access token, refreshing when expired (or when
    /// `forceRefresh` is set because the server just rejected one). Concurrent
    /// callers share a single in-flight refresh.
    func validAccessToken(forceRefresh: Bool = false) async throws -> String {
        guard let tokens else { throw APIError.unauthorized }
        if !forceRefresh, tokens.expiresAt.timeIntervalSince(now()) > 30 {
            return tokens.accessToken
        }
        if let refreshTask {
            return try await refreshTask.value.accessToken
        }
        guard let client else { throw APIError.unauthorized }
        let refreshToken = tokens.refreshToken
        let task = Task { try await client.refresh(refreshToken: refreshToken) }
        refreshTask = task
        defer { refreshTask = nil }
        do {
            let fresh = try await task.value
            self.tokens = fresh
            try? keychain.save(fresh, key: Key.tokens)
            return fresh.accessToken
        } catch {
            switch error {
            case APIError.unauthorized, APIError.api(code: "unauthorized", message: _):
                await forceSignOut()
            default:
                break
            }
            throw error
        }
    }
}
