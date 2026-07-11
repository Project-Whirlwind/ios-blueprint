import Foundation

enum APIError: Error, Equatable {
    /// Server returned an error envelope (code is machine-readable, e.g. "validation_failed").
    case api(code: String, message: String)
    /// Non-2xx response without a decodable error envelope.
    case http(status: Int)
    /// Authentication is missing, expired, or was revoked.
    case unauthorized
    /// The request never reached the server (offline, DNS, timeout).
    case transport(String)
    /// The response body did not match the expected shape.
    case decoding(String)

    var userMessage: String {
        switch self {
        case .api(_, let message): message
        case .http(let status): "Server error (\(status))."
        case .unauthorized: "Your session has expired. Please sign in again."
        case .transport: "Could not reach the server."
        case .decoding: "Received an unexpected response from the server."
        }
    }
}
