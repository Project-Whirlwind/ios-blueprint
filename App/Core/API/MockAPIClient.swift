import Foundation

/// In-memory backend seeded from bundled fixtures. Accepts any well-formed
/// email/password. Keeps the app fully usable with no server: previews,
/// UI tests, demos, and development before the product backend exists.
actor MockAPIClient: APIClient {
    private var items: [Item]
    private var signedIn = false

    init() {
        items = Self.loadFixtures()
    }

    private static func loadFixtures() -> [Item] {
        guard
            let url = Bundle.main.url(forResource: "items", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let envelope = try? APIJSON.decoder.decode(DataEnvelope<[Item]>.self, from: data)
        else { return [] }
        return envelope.data
    }

    // MARK: - Auth

    func signIn(email: String, password: String) async throws -> SignInResult {
        guard email.contains("@"), email.contains("."), !password.isEmpty else {
            throw APIError.api(code: "unauthorized", message: "Invalid email or password.")
        }
        signedIn = true
        return SignInResult(
            tokens: TokenPair(
                accessToken: "mock-access-\(UUID().uuidString)",
                refreshToken: "mock-refresh-\(UUID().uuidString)",
                expiresAt: Date().addingTimeInterval(900)
            ),
            user: User(id: UUID(), email: email)
        )
    }

    func refresh(refreshToken: String) async throws -> TokenPair {
        TokenPair(
            accessToken: "mock-access-\(UUID().uuidString)",
            refreshToken: "mock-refresh-\(UUID().uuidString)",
            expiresAt: Date().addingTimeInterval(900)
        )
    }

    func revoke() async throws {
        signedIn = false
    }

    // MARK: - Items

    func listItems(page: Int, perPage: Int) async throws -> [Item] {
        let sorted = items.sorted { $0.updatedAt > $1.updatedAt }
        let start = (page - 1) * perPage
        guard start < sorted.count else { return [] }
        return Array(sorted[start..<min(start + perPage, sorted.count)])
    }

    func item(id: UUID) async throws -> Item {
        guard let item = items.first(where: { $0.id == id }) else {
            throw APIError.api(code: "not_found", message: "Item not found.")
        }
        return item
    }

    func createItem(_ draft: ItemDraft) async throws -> Item {
        guard !draft.title.isEmpty else {
            throw APIError.api(code: "validation_failed", message: "Title can't be blank.")
        }
        let now = Date()
        let item = Item(
            id: UUID(),
            title: draft.title,
            subtitle: draft.subtitle.isEmpty ? nil : draft.subtitle,
            body: draft.body.isEmpty ? nil : draft.body,
            tags: draft.tags,
            insertedAt: now,
            updatedAt: now
        )
        items.append(item)
        return item
    }

    func updateItem(id: UUID, _ draft: ItemDraft) async throws -> Item {
        guard let index = items.firstIndex(where: { $0.id == id }) else {
            throw APIError.api(code: "not_found", message: "Item not found.")
        }
        guard !draft.title.isEmpty else {
            throw APIError.api(code: "validation_failed", message: "Title can't be blank.")
        }
        var item = items[index]
        item.title = draft.title
        item.subtitle = draft.subtitle.isEmpty ? nil : draft.subtitle
        item.body = draft.body.isEmpty ? nil : draft.body
        item.tags = draft.tags
        item.updatedAt = Date()
        items[index] = item
        return item
    }

    func deleteItem(id: UUID) async throws {
        guard items.contains(where: { $0.id == id }) else {
            throw APIError.api(code: "not_found", message: "Item not found.")
        }
        items.removeAll { $0.id == id }
    }
}
