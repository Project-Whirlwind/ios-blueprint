import Foundation
import Testing

@testable import Blueprint

struct EnvelopeTests {
    @Test func decodesCollectionEnvelopeWithMeta() throws {
        let json = """
            {
              "data": [
                {
                  "id": "0b8f4a2e-1c3d-4e5f-8a9b-0c1d2e3f4a5b",
                  "title": "A note",
                  "subtitle": null,
                  "body": "text",
                  "tags": ["one", "two"],
                  "inserted_at": "2026-07-08T14:22:00Z",
                  "updated_at": "2026-07-09T09:10:00.123Z"
                }
              ],
              "meta": { "total": 1, "page": 1, "per_page": 25 }
            }
            """
        let envelope = try APIJSON.decoder.decode(
            DataEnvelope<[Item]>.self, from: Data(json.utf8))
        #expect(envelope.data.count == 1)
        #expect(envelope.data[0].title == "A note")
        #expect(envelope.data[0].subtitle == nil)
        #expect(envelope.data[0].tags == ["one", "two"])
        #expect(envelope.meta == Meta(total: 1, page: 1, perPage: 25))
    }

    @Test func decodesDatesWithAndWithoutFractionalSeconds() throws {
        let plain = """
            {"data": {"id": "0b8f4a2e-1c3d-4e5f-8a9b-0c1d2e3f4a5b", "title": "x", \
            "subtitle": null, "body": null, "tags": [], \
            "inserted_at": "2026-07-08T14:22:00Z", "updated_at": "2026-07-08T14:22:00.500Z"}}
            """
        let item = try APIJSON.decoder.decode(DataEnvelope<Item>.self, from: Data(plain.utf8)).data
        #expect(item.updatedAt.timeIntervalSince(item.insertedAt) == 0.5)
    }

    @Test func decodesErrorEnvelope() throws {
        let json = """
            {
              "error": {
                "code": "validation_failed",
                "message": "Title can't be blank",
                "details": [{ "field": "title", "message": "can't be blank" }]
              }
            }
            """
        let envelope = try APIJSON.decoder.decode(ErrorEnvelope.self, from: Data(json.utf8))
        #expect(envelope.error.code == "validation_failed")
        #expect(envelope.error.details == [FieldError(field: "title", message: "can't be blank")])
    }

    @Test func decodesAuthTokensResponse() throws {
        let json = """
            {
              "data": {
                "access_token": "jwt-here",
                "refresh_token": "opaque-here",
                "expires_in": 900,
                "user": { "id": "0b8f4a2e-1c3d-4e5f-8a9b-0c1d2e3f4a5b", "email": "a@b.c" }
              }
            }
            """
        let response = try APIJSON.decoder.decode(
            DataEnvelope<AuthTokensResponse>.self, from: Data(json.utf8)
        ).data
        let now = Date(timeIntervalSince1970: 1_000_000)
        let pair = response.tokenPair(now: now)
        #expect(pair.accessToken == "jwt-here")
        #expect(pair.expiresAt == now.addingTimeInterval(900))
        #expect(response.user?.email == "a@b.c")
    }

    @Test func encoderRoundTripsSnakeCaseAndDates() throws {
        let item = Item(
            id: UUID(),
            title: "t",
            subtitle: "s",
            body: nil,
            tags: ["x"],
            insertedAt: Date(timeIntervalSince1970: 1_780_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_780_000_000)
        )
        let data = try APIJSON.encoder.encode(item)
        let json = String(decoding: data, as: UTF8.self)
        #expect(json.contains("inserted_at"))
        let decoded = try APIJSON.decoder.decode(Item.self, from: data)
        #expect(decoded == item)
    }
}
