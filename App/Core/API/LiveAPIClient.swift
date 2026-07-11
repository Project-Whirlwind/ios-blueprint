import Foundation

/// URLSession client for a Phoenix backend following the platform API standards:
/// versioned routes, bearer JWT auth, data/error envelopes, snake_case JSON.
struct LiveAPIClient: APIClient {
    let baseURL: URL
    /// Returns a valid access token, refreshing first when `forceRefresh` is true.
    /// Wired to AuthSession.validAccessToken by the composition root.
    let tokenProvider: @Sendable (_ forceRefresh: Bool) async throws -> String
    /// Called when the server rejects a freshly refreshed token; signs the user out.
    let onUnauthorized: @Sendable () async -> Void
    var session: URLSession = .shared

    // MARK: - Auth endpoints (unauthenticated)

    func signIn(email: String, password: String) async throws -> SignInResult {
        let body = try APIJSON.encoder.encode(["email": email, "password": password])
        let data = try await send(request(method: "POST", path: "/v1/auth/token", body: body))
        let response = try decode(DataEnvelope<AuthTokensResponse>.self, from: data).data
        guard let user = response.user else {
            throw APIError.decoding("auth/token response is missing the user")
        }
        return SignInResult(tokens: response.tokenPair(), user: user)
    }

    func refresh(refreshToken: String) async throws -> TokenPair {
        let body = try APIJSON.encoder.encode(["refresh_token": refreshToken])
        let data = try await send(request(method: "POST", path: "/v1/auth/refresh", body: body))
        return try decode(DataEnvelope<AuthTokensResponse>.self, from: data).data.tokenPair()
    }

    func revoke() async throws {
        _ = try await sendAuthorized(method: "DELETE", path: "/v1/auth/token")
    }

    // MARK: - Items
    // "items" is the template's placeholder resource; instantiation points these
    // paths at the product resource (e.g. /v1/entries). See docs/INSTANTIATE.md.

    func listItems(page: Int, perPage: Int) async throws -> [Item] {
        let data = try await sendAuthorized(
            method: "GET", path: "/v1/items?page=\(page)&per_page=\(perPage)")
        return try decode(DataEnvelope<[Item]>.self, from: data).data
    }

    func item(id: UUID) async throws -> Item {
        let data = try await sendAuthorized(method: "GET", path: "/v1/items/\(id.uuidString)")
        return try decode(DataEnvelope<Item>.self, from: data).data
    }

    func createItem(_ draft: ItemDraft) async throws -> Item {
        let body = try APIJSON.encoder.encode(draft)
        let data = try await sendAuthorized(
            method: "POST", path: "/v1/items", body: body, idempotent: true)
        return try decode(DataEnvelope<Item>.self, from: data).data
    }

    func updateItem(id: UUID, _ draft: ItemDraft) async throws -> Item {
        let body = try APIJSON.encoder.encode(draft)
        let data = try await sendAuthorized(
            method: "PATCH", path: "/v1/items/\(id.uuidString)", body: body)
        return try decode(DataEnvelope<Item>.self, from: data).data
    }

    func deleteItem(id: UUID) async throws {
        _ = try await sendAuthorized(method: "DELETE", path: "/v1/items/\(id.uuidString)")
    }

    // MARK: - Plumbing

    private func request(method: String, path: String, body: Data? = nil) -> URLRequest {
        var request = URLRequest(url: URL(string: path, relativeTo: baseURL)!)
        request.httpMethod = method
        request.httpBody = body
        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return request
    }

    /// Sends with a bearer token; on 401 refreshes once and retries once.
    private func sendAuthorized(
        method: String, path: String, body: Data? = nil, idempotent: Bool = false
    ) async throws -> Data {
        var req = request(method: method, path: path, body: body)
        if idempotent {
            req.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        }
        req.setValue(
            "Bearer \(try await tokenProvider(false))", forHTTPHeaderField: "Authorization")
        do {
            return try await send(req)
        } catch APIError.unauthorized {
            req.setValue(
                "Bearer \(try await tokenProvider(true))", forHTTPHeaderField: "Authorization")
            do {
                return try await send(req)
            } catch APIError.unauthorized {
                await onUnauthorized()
                throw APIError.unauthorized
            }
        }
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIError.transport("Non-HTTP response")
        }
        switch http.statusCode {
        case 200...299:
            return data
        case 401:
            throw APIError.unauthorized
        default:
            if let envelope = try? APIJSON.decoder.decode(ErrorEnvelope.self, from: data) {
                throw APIError.api(code: envelope.error.code, message: envelope.error.message)
            }
            throw APIError.http(status: http.statusCode)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try APIJSON.decoder.decode(type, from: data)
        } catch {
            throw APIError.decoding(String(describing: error))
        }
    }
}
