import Foundation
import Testing

@testable import Blueprint

struct MockAPIClientTests {
    @Test func signInAcceptsAnyWellFormedCredentials() async throws {
        let client = MockAPIClient()
        let result = try await client.signIn(email: "demo@example.com", password: "anything")
        #expect(result.user.email == "demo@example.com")
        #expect(!result.tokens.accessToken.isEmpty)
    }

    @Test func signInRejectsMalformedEmail() async {
        let client = MockAPIClient()
        await #expect(
            throws: APIError.api(code: "unauthorized", message: "Invalid email or password.")
        ) {
            _ = try await client.signIn(email: "not-an-email", password: "pw")
        }
    }

    @Test func crudRoundTrip() async throws {
        let client = MockAPIClient()
        var draft = ItemDraft()
        draft.title = "New thing"
        draft.tags = ["test"]

        let created = try await client.createItem(draft)
        #expect(created.title == "New thing")

        let fetched = try await client.item(id: created.id)
        #expect(fetched == created)

        draft.title = "Renamed thing"
        let updated = try await client.updateItem(id: created.id, draft)
        #expect(updated.title == "Renamed thing")

        try await client.deleteItem(id: created.id)
        await #expect(throws: APIError.api(code: "not_found", message: "Item not found.")) {
            _ = try await client.item(id: created.id)
        }
    }

    @Test func createRequiresTitle() async {
        let client = MockAPIClient()
        await #expect(
            throws: APIError.api(code: "validation_failed", message: "Title can't be blank.")
        ) {
            _ = try await client.createItem(ItemDraft())
        }
    }

    @Test func listSortsByUpdatedAtDescending() async throws {
        let client = MockAPIClient()
        var draft = ItemDraft()
        draft.title = "Most recent"
        _ = try await client.createItem(draft)
        let items = try await client.listItems(page: 1, perPage: 100)
        #expect(items.first?.title == "Most recent")
    }
}
