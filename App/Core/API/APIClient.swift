import Foundation

struct SignInResult: Sendable {
    let tokens: TokenPair
    let user: User
}

/// The app's entire backend surface. `LiveAPIClient` talks to a Phoenix backend
/// following platform-docs/standards/api-design.md; `MockAPIClient` is an
/// in-memory implementation seeded from bundled fixtures.
protocol APIClient: Sendable {
    func signIn(email: String, password: String) async throws -> SignInResult
    func refresh(refreshToken: String) async throws -> TokenPair
    func revoke() async throws

    func listItems(page: Int, perPage: Int) async throws -> [Item]
    func item(id: UUID) async throws -> Item
    func createItem(_ draft: ItemDraft) async throws -> Item
    func updateItem(id: UUID, _ draft: ItemDraft) async throws -> Item
    func deleteItem(id: UUID) async throws
}
