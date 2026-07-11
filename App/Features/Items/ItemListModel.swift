import Foundation
import Observation

/// Owns the items collection: read-through cached loads, client-side search,
/// and write-through mutations.
@MainActor
@Observable
final class ItemListModel {
    var items: [Item] = []
    var searchText = ""
    /// True when the last fetch failed but cached data is showing.
    var isOffline = false
    var errorMessage: String?
    private(set) var hasLoaded = false

    private let client: any APIClient
    private let cache: ResponseCache
    private static let cacheKey = "v1_items"

    init(client: any APIClient, cache: ResponseCache) {
        self.client = client
        self.cache = cache
    }

    var filtered: [Item] {
        guard !searchText.isEmpty else { return items }
        return items.filter { item in
            item.title.localizedCaseInsensitiveContains(searchText)
                || (item.subtitle?.localizedCaseInsensitiveContains(searchText) ?? false)
                || item.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    /// Stale-while-revalidate: publish cached items immediately, then replace
    /// them with the fresh response (which also updates the cache).
    func load() async {
        if items.isEmpty, let cached = await cache.read([Item].self, key: Self.cacheKey) {
            items = cached
        }
        do {
            let fresh = try await client.listItems(page: 1, perPage: 100)
            items = fresh
            isOffline = false
            errorMessage = nil
            await cache.write(fresh, key: Self.cacheKey)
        } catch let error as APIError {
            if case .transport = error, !items.isEmpty {
                isOffline = true
            } else {
                errorMessage = error.userMessage
            }
        } catch {
            errorMessage = APIError.transport(error.localizedDescription).userMessage
        }
        hasLoaded = true
    }

    func create(_ draft: ItemDraft) async throws {
        let item = try await client.createItem(draft)
        items.insert(item, at: 0)
        await cache.write(items, key: Self.cacheKey)
    }

    func update(id: UUID, _ draft: ItemDraft) async throws {
        let updated = try await client.updateItem(id: id, draft)
        if let index = items.firstIndex(where: { $0.id == id }) {
            items[index] = updated
        }
        await cache.write(items, key: Self.cacheKey)
    }

    func delete(id: UUID) async throws {
        try await client.deleteItem(id: id)
        items.removeAll { $0.id == id }
        await cache.write(items, key: Self.cacheKey)
    }

    func item(id: UUID) -> Item? {
        items.first { $0.id == id }
    }
}
