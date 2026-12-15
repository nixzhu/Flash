import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import Flash

@Test func pathWithoutLeadingSlashIsRequested() throws {
    let request = FlashRequest.get(host: "example.com", path: "search")
    let urlRequest = try request.urlRequest

    #expect(urlRequest.url?.absoluteString == "https://example.com/search")
    #expect(request.path == "search")
}

@Test func queriesDropNilValuesAndSortKeys() throws {
    let request = FlashRequest.get(
        host: "example.com",
        path: "/search",
        query: [
            "b": 1,
            "a": "x y",
            "empty": nil as String?,
            "q": "a&b",
        ]
    )

    #expect(try request.urlRequest.url?.absoluteString == "https://example.com/search?a=x%20y&b=1&q=a%26b")
}

@Test func duplicateQueryKeysKeepTheLastValue() {
    let query = FlashRequest.Query(
        dictionaryLiteral: ("a", 1),
        ("a", 2),
        ("b", "x"),
        ("b", nil)
    )

    #expect(query.dictionary["a"] as? Int == 2)
    #expect(query.dictionary.keys.contains("b") == false)
}

@Test func duplicateJSONKeysKeepTheLastValueAndDropNil() throws {
    let body = FlashRequest.JSONDictionary(
        dictionaryLiteral: ("a", 1),
        ("a", 2),
        ("b", "gone"),
        ("b", nil)
    )

    let request = try FlashRequest.post(
        host: "example.com",
        path: "/post",
        jsonBody: body
    )

    let data = try #require(request.body)
    let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: NSNumber])

    #expect(object["a"]?.intValue == 2)
    #expect(object["b"] == nil)
}

@Test func nilJSONBodyDoesNotSetContentType() throws {
    let request = try FlashRequest.post(
        host: "example.com",
        path: "/post",
        jsonBody: nil as FlashRequest.JSONDictionary?
    )

    #expect(request.body == nil)
    #expect(request.headerFields.isEmpty)
}

@Test func existingContentTypeIsKept() throws {
    let request = try FlashRequest.patch(
        host: "example.com",
        path: "/item",
        headerFields: [
            .init(name: "content-type", value: "application/merge-patch+json"),
        ],
        jsonBody: [
            "planet": "Earth",
        ]
    )

    #expect(request.headerValues(for: "Content-Type") == ["application/merge-patch+json"])
}

@Test func jsonArrayDropsNilElements() throws {
    let body = FlashRequest.JSONArray(arrayLiteral: "a", nil, "b")
    let request = try FlashRequest.post(host: "example.com", path: "/post", jsonBody: body)
    let data = try #require(request.body)
    let array = try #require(JSONSerialization.jsonObject(with: data) as? [String])

    #expect(array == ["a", "b"])
    #expect(request.headerValue(for: "Content-Type") == "application/json")
}

@Test func emptyHostIsRejected() {
    let request = FlashRequest.get(host: "", path: "/")

    #expect(throws: FlashError.invalidURL) {
        try request.urlRequest
    }
}

@Test func nonPositiveTimeoutIsRejected() {
    var request = FlashRequest.get(host: "example.com", path: "/")
    request.timeoutInterval = 0

    #expect(throws: FlashError.invalidTimeout(0)) {
        try request.urlRequest
    }
}

@Test func fixedDelayDoesNotGrowAndStopsAtMaxCount() throws {
    let policy = FlashRequest.RetryPolicy.delay(seconds: 1.5, retries: 2)
    var request = FlashRequest.get(host: "example.com", path: "/", retryPolicy: policy)

    #expect(try request.retryDelayNanoseconds() == 1_500_000_000)
    request = try #require(request.nextRetry())
    #expect(try request.retryDelayNanoseconds() == 1_500_000_000)
    request = try #require(request.nextRetry())
    #expect(request.nextRetry() == nil)
}

@Test func exponentialDelayStartsAtUnit() throws {
    var request = FlashRequest.get(
        host: "example.com",
        path: "/",
        retryPolicy: .exponentialDelay(seconds: 2, retries: 3)
    )

    #expect(try request.retryDelayNanoseconds() == 2_000_000_000)
    request = try #require(request.nextRetry())
    #expect(try request.retryDelayNanoseconds() == 4_000_000_000)
    request = try #require(request.nextRetry())
    #expect(try request.retryDelayNanoseconds() == 8_000_000_000)
    #expect(FlashRequest.RetryPolicy.standard == .exponentialDelay(seconds: 2, retries: 3))
}

@Test func overflowingDelayDoesNotTrap() {
    let request = FlashRequest.get(
        host: "example.com",
        path: "/",
        retryPolicy: .exponentialDelay(seconds: 1e200, retries: 1)
    )

    #expect(throws: FlashError.invalidRetryPolicy) {
        try request.retryDelayNanoseconds()
    }
}

@Test func retryCountAboveTheLimitIsRejected() {
    let request = FlashRequest.get(
        host: "example.com",
        path: "/",
        retryPolicy: .delay(seconds: 1, retries: FlashRequest.RetryPolicy.maximumCount + 1)
    )

    #expect(throws: FlashError.invalidRetryPolicy) {
        try request.validateRetryPolicy()
    }
}

@Test func headerParserKeepsStringsAndNumbersAndDropsOtherValues() {
    final class OpaqueValue {}

    let fields = FlashHeaderField.parsed(
        from: [
            "X-Name": "Nix",
            "Content-Length": NSNumber(value: 12),
            "X-Drop": OpaqueValue(),
            1: "ignored",
        ]
    )

    #expect(fields.values(for: "x-name") == ["Nix"])
    #expect(fields.values(for: "Content-Length") == ["12"])
    #expect(fields.contains { $0.name == "X-Drop" } == false)
}

@Test func validateReturnsTheResponse() throws {
    let response = FlashResponse(
        request: FlashRequest.get(host: "example.com", path: "/"),
        statusCode: 201,
        headerFields: [
            .init(name: "X-Trace", value: "one"),
            .init(name: "x-trace", value: "two"),
        ],
        body: Data(#"{"name":"Nix"}"#.utf8)
    )

    #expect(response.isSuccess)
    #expect(response.headerValues(for: "X-Trace") == ["one", "two"])

    let accepted = try response.validate()
    #expect(accepted.statusCode == 201)
    #expect(accepted.body == Data(#"{"name":"Nix"}"#.utf8))

    let failed = FlashResponse(
        request: response.request,
        statusCode: 503,
        headerFields: [],
        body: Data("busy".utf8)
    )

    #expect(throws: FlashError.unacceptableStatus(code: 503, body: Data("busy".utf8))) {
        try failed.validate()
    }
}
