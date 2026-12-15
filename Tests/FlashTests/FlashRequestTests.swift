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
        queries: [
            "b": 1,
            "a": "x y",
            "empty": nil as String?,
            "q": "a&b",
        ]
    )

    #expect(try request.urlRequest.url?.absoluteString == "https://example.com/search?a=x%20y&b=1&q=a%26b")
}

@Test func duplicateQueryKeysKeepTheLastValue() {
    let queries = FlashRequest.QueryDictionary(
        dictionaryLiteral: ("a", 1),
        ("a", 2),
        ("b", "x"),
        ("b", nil)
    )

    #expect(queries.dictionary["a"] as? Int == 2)
    #expect(queries.dictionary.keys.contains("b") == false)
}

@Test func duplicateJSONKeysKeepTheLastValueAndDropNil() throws {
    let body = FlashRequest.JSONBodyDictionary(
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
        jsonBody: nil as FlashRequest.JSONBodyDictionary?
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

    #expect(request.headerValues(named: "Content-Type") == ["application/merge-patch+json"])
}

@Test func jsonArrayDropsNilElements() throws {
    let body = FlashRequest.JSONBodyArray(arrayLiteral: "a", nil, "b")
    let request = try FlashRequest.post(host: "example.com", path: "/post", jsonBody: body)
    let data = try #require(request.body)
    let array = try #require(JSONSerialization.jsonObject(with: data) as? [String])

    #expect(array == ["a", "b"])
    #expect(request.headerValue(named: "Content-Type") == "application/json")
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
    let policy = FlashRequest.RetryPolicy.delay(unit: 1.5, count: 0, maxCount: 2)
    #expect(try policy.delayNanoseconds() == 1_500_000_000)

    var request = FlashRequest.get(host: "example.com", path: "/", retryPolicy: policy)
    request = try #require(request.nextRetry())
    #expect(try request.retryDelayNanoseconds() == 1_500_000_000)
    request = try #require(request.nextRetry())
    #expect(request.nextRetry() == nil)
}

@Test func exponentialDelayStartsAtUnit() throws {
    let first = FlashRequest.RetryPolicy.exponentialDelay(unit: 2, count: 0, maxCount: 3)
    let second = FlashRequest.RetryPolicy.exponentialDelay(unit: 2, count: 1, maxCount: 3)
    let third = FlashRequest.RetryPolicy.exponentialDelay(unit: 2, count: 2, maxCount: 3)

    #expect(try first.delayNanoseconds() == 2_000_000_000)
    #expect(try second.delayNanoseconds() == 4_000_000_000)
    #expect(try third.delayNanoseconds() == 8_000_000_000)
    #expect(FlashRequest.RetryPolicy.standard == first)
}

@Test func overflowingDelayDoesNotTrap() {
    let policy = FlashRequest.RetryPolicy.exponentialDelay(unit: 1e200, count: 0, maxCount: 1)

    #expect(throws: FlashError.invalidRetryPolicy) {
        try policy.delayNanoseconds()
    }
}

@Test func retryCountAboveTheLimitIsRejected() {
    let request = FlashRequest.get(
        host: "example.com",
        path: "/",
        retryPolicy: .delay(unit: 1, count: 0, maxCount: FlashRequest.RetryPolicy.maximumCount + 1)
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

    #expect(fields.values(named: "x-name") == ["Nix"])
    #expect(fields.values(named: "Content-Length") == ["12"])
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
    #expect(response.headerValues(named: "X-Trace") == ["one", "two"])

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
