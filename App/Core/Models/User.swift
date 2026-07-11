import Foundation

struct User: Codable, Hashable, Sendable {
    let id: UUID
    let email: String
}
