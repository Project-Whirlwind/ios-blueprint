import Foundation
import Testing

@testable import Blueprint

struct ResponseCacheTests {
    private func makeCache() -> ResponseCache {
        ResponseCache(
            directory: FileManager.default.temporaryDirectory
                .appendingPathComponent("cache-tests-\(UUID().uuidString)", isDirectory: true)
        )
    }

    @Test func writeThenReadRoundTrips() async throws {
        let cache = makeCache()
        let items = [
            Item(
                id: UUID(), title: "cached", subtitle: nil, body: nil, tags: [],
                insertedAt: Date(timeIntervalSince1970: 1_780_000_000),
                updatedAt: Date(timeIntervalSince1970: 1_780_000_000)
            )
        ]
        await cache.write(items, key: "v1_items")
        let loaded = await cache.read([Item].self, key: "v1_items")
        #expect(loaded == items)
        await cache.wipe()
    }

    @Test func missingKeyReturnsNil() async {
        let cache = makeCache()
        let loaded = await cache.read([Item].self, key: "nothing_here")
        #expect(loaded == nil)
    }

    @Test func wipeRemovesEverything() async throws {
        let cache = makeCache()
        await cache.write(["a"], key: "one")
        await cache.write(["b"], key: "two")
        #expect(await cache.entryCount == 2)
        await cache.wipe()
        #expect(await cache.entryCount == 0)
        let loaded = await cache.read([String].self, key: "one")
        #expect(loaded == nil)
    }

    @Test func keysAreSanitizedToFilenames() async {
        let cache = makeCache()
        await cache.write(["x"], key: "/v1/items?page=1")
        let loaded = await cache.read([String].self, key: "/v1/items?page=1")
        #expect(loaded == ["x"])
        await cache.wipe()
    }
}
