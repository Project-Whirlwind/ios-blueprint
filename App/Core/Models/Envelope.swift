import Foundation

/// Response envelopes per platform-docs/standards/api-design.md:
/// success is `{"data": ...}` (collections add `"meta"`), errors are
/// `{"error": {"code", "message", "details"}}`.
struct DataEnvelope<T: Decodable & Sendable>: Decodable, Sendable {
    let data: T
    let meta: Meta?
}

struct Meta: Decodable, Sendable, Equatable {
    let total: Int
    let page: Int
    let perPage: Int
}

struct ErrorEnvelope: Decodable, Sendable {
    struct Body: Decodable, Sendable {
        let code: String
        let message: String
        let details: [FieldError]?
    }
    let error: Body
}

struct FieldError: Decodable, Sendable, Equatable {
    let field: String
    let message: String
}

/// JSON coding configured for the platform API: snake_case keys, ISO 8601 UTC
/// dates with or without fractional seconds.
enum APIJSON {
    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            if let date = plain.date(from: string) ?? fractional.date(from: string) {
                return date
            }
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "Unrecognized ISO 8601 date: \(string)"
                )
            )
        }
        return decoder
    }()

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(plain.string(from: date))
        }
        return encoder
    }()

    // ISO8601DateFormatter is documented thread-safe; Sendable adoption just lags.
    nonisolated(unsafe) private static let plain: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    nonisolated(unsafe) private static let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}
