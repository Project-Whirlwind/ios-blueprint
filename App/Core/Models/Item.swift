import Foundation

/// The generic resource the template's list/detail UI is built over.
/// Instantiation maps this onto the product's resource (MindBlossom entries,
/// Aliqua shelf items): rename fields here, in ItemDraft, and in the fixtures.
struct Item: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var subtitle: String?
    var body: String?
    var tags: [String]
    let insertedAt: Date
    var updatedAt: Date
}

/// Fields the client sends when creating or updating an item.
struct ItemDraft: Codable, Sendable, Equatable {
    var title: String = ""
    var subtitle: String = ""
    var body: String = ""
    var tags: [String] = []

    init() {}

    init(from item: Item) {
        title = item.title
        subtitle = item.subtitle ?? ""
        body = item.body ?? ""
        tags = item.tags
    }
}
