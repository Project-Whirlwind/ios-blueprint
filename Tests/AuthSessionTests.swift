import Foundation
import Testing

@testable import Blueprint

/// Controllable APIClient double for exercising the refresh state machine.
actor StubClient: APIClient {
    var refreshCount = 0
    var refreshDelay: Duration = .zero
    var refreshError: APIError?
    var refreshResult = TokenPair(
        accessToken: "fresh-access",
        refreshToken: "fresh-refresh",
        expiresAt: Date().addingTimeInterval(900)
    )

    func setRefreshError(_ error: APIError?) { refreshError = error }
    func setRefreshDelay(_ delay: Duration) { refreshDelay = delay }

    func refresh(refreshToken: String) async throws -> TokenPair {
        refreshCount += 1
        try await Task.sleep(for: refreshDelay)
        if let refreshError { throw refreshError }
        return refreshResult
    }

    func signIn(email: String, password: String) async throws -> SignInResult {
        SignInResult(
            tokens: TokenPair(
                accessToken: "signin-access",
                refreshToken: "signin-refresh",
                expiresAt: Date().addingTimeInterval(900)
            ),
            user: User(id: UUID(), email: email)
        )
    }

    func revoke() async throws {}
    func listItems(page: Int, perPage: Int) async throws -> [Item] { [] }
    func item(id: UUID) async throws -> Item { throw APIError.http(status: 404) }
    func createItem(_ draft: ItemDraft) async throws -> Item { throw APIError.http(status: 500) }
    func updateItem(id: UUID, _ draft: ItemDraft) async throws -> Item {
        throw APIError.http(status: 500)
    }
    func deleteItem(id: UUID) async throws {}
}

@MainActor
struct AuthSessionTests {
    private func makeSession(client: StubClient) -> (AuthSession, KeychainStore) {
        let keychain = KeychainStore(service: "auth-tests-\(UUID().uuidString)")
        let session = AuthSession(keychain: keychain)
        session.client = client
        return (session, keychain)
    }

    @Test func signInStoresUserAndPersistsTokens() async throws {
        let client = StubClient()
        let (session, keychain) = makeSession(client: client)
        await session.signIn(email: "a@b.c", password: "pw")
        #expect(session.user?.email == "a@b.c")
        #expect(keychain.load(TokenPair.self, key: "tokens")?.accessToken == "signin-access")
        keychain.wipe()
    }

    @Test func validTokenIsReturnedWithoutRefresh() async throws {
        let client = StubClient()
        let (session, keychain) = makeSession(client: client)
        await session.signIn(email: "a@b.c", password: "pw")
        let token = try await session.validAccessToken()
        #expect(token == "signin-access")
        #expect(await client.refreshCount == 0)
        keychain.wipe()
    }

    @Test func expiredTokenTriggersRefreshAndPersists() async throws {
        let client = StubClient()
        let keychain = KeychainStore(service: "auth-tests-\(UUID().uuidString)")
        try keychain.save(
            TokenPair(
                accessToken: "stale",
                refreshToken: "refresh-me",
                expiresAt: Date().addingTimeInterval(-60)
            ),
            key: "tokens"
        )
        let session = AuthSession(keychain: keychain)
        session.client = client
        let token = try await session.validAccessToken()
        #expect(token == "fresh-access")
        #expect(await client.refreshCount == 1)
        #expect(keychain.load(TokenPair.self, key: "tokens")?.accessToken == "fresh-access")
        keychain.wipe()
    }

    @Test func concurrentCallersShareOneRefresh() async throws {
        let client = StubClient()
        await client.setRefreshDelay(.milliseconds(100))
        let keychain = KeychainStore(service: "auth-tests-\(UUID().uuidString)")
        try keychain.save(
            TokenPair(
                accessToken: "stale",
                refreshToken: "refresh-me",
                expiresAt: Date().addingTimeInterval(-60)
            ),
            key: "tokens"
        )
        let session = AuthSession(keychain: keychain)
        session.client = client
        async let first = session.validAccessToken()
        async let second = session.validAccessToken()
        let tokens = try await (first, second)
        #expect(tokens.0 == "fresh-access")
        #expect(tokens.1 == "fresh-access")
        #expect(await client.refreshCount == 1)
        keychain.wipe()
    }

    @Test func rejectedRefreshSignsOut() async throws {
        let client = StubClient()
        await client.setRefreshError(.unauthorized)
        let keychain = KeychainStore(service: "auth-tests-\(UUID().uuidString)")
        try keychain.save(
            TokenPair(
                accessToken: "stale",
                refreshToken: "revoked",
                expiresAt: Date().addingTimeInterval(-60)
            ),
            key: "tokens"
        )
        try keychain.save(User(id: UUID(), email: "a@b.c"), key: "user")
        let session = AuthSession(keychain: keychain)
        session.client = client
        #expect(session.user != nil)
        await #expect(throws: APIError.unauthorized) {
            _ = try await session.validAccessToken()
        }
        #expect(session.user == nil)
        #expect(keychain.load(TokenPair.self, key: "tokens") == nil)
        keychain.wipe()
    }

    @Test func signOutClearsStateAndRunsHook() async throws {
        let client = StubClient()
        let (session, keychain) = makeSession(client: client)
        await session.signIn(email: "a@b.c", password: "pw")
        let flag = SignOutFlag()
        session.onSignOut = { await flag.set() }
        await session.signOut()
        #expect(session.user == nil)
        #expect(await flag.value)
        keychain.wipe()
    }
}

actor SignOutFlag {
    var value = false
    func set() { value = true }
}
