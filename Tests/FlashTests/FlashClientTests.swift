import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import Flash

/// `URLProtocol` stub shared by this suite. Tests are serialized so they do not replace each
/// other's responder.
@Suite(.serialized)
struct FlashClientTests {
    private struct StubResponse: Sendable {
        var statusCode: Int
        var headers: [String: String] = [:]
        var body: Data = .init()
    }

    private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
        nonisolated(unsafe) static var hits = 0

        nonisolated(unsafe) static var responder: @Sendable (URLRequest) -> Result<StubResponse, Error> = { _ in
            .failure(URLError(.unknown))
        }

        override class func canInit(with request: URLRequest) -> Bool {
            true
        }

        override class func canonicalRequest(for request: URLRequest) -> URLRequest {
            request
        }

        override func startLoading() {
            Self.hits += 1

            switch Self.responder(request) {
            case .success(let response):
                let http = HTTPURLResponse(
                    url: request.url ?? URL(string: "https://example.com")!,
                    statusCode: response.statusCode,
                    httpVersion: "HTTP/1.1",
                    headerFields: response.headers
                )!
                client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: response.body)
                client?.urlProtocolDidFinishLoading(self)
            case .failure(let error):
                client?.urlProtocol(self, didFailWithError: error)
            }
        }

        override func stopLoading() {}
    }

    private final class RequestCounter: FlashMiddleware, @unchecked Sendable {
        nonisolated(unsafe) var requestCount = 0

        func interceptRequest(_ request: FlashRequest) async throws -> FlashRequest {
            requestCount += 1
            var request = request
            request.headerFields.append(.init(name: "X-Attempt", value: "\(requestCount)"))
            return request
        }
    }

    private struct RetryServerErrors: FlashMiddleware {
        func interceptResponse(
            _ response: FlashResponse,
            retry: () async throws -> FlashResponse
        ) async throws -> FlashResponse {
            guard response.statusCode == 500 else { return response }

            return try await retry()
        }
    }

    private struct ThrowingMiddleware: FlashMiddleware {
        struct Boom: Error {}

        func interceptResponse(
            _ response: FlashResponse,
            retry: () async throws -> FlashResponse
        ) async throws -> FlashResponse {
            throw Boom()
        }
    }

    private func client(
        middlewares: [any FlashMiddleware] = [],
        responder: @escaping @Sendable (URLRequest) -> Result<StubResponse, Error>
    ) -> FlashClient {
        StubURLProtocol.hits = 0
        StubURLProtocol.responder = responder

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return FlashClient(session: URLSession(configuration: configuration), middlewares: middlewares)
    }

    @Test func transportFailureRetriesUntilMaxCountAndRerunsMiddleware() async throws {
        let counter = RequestCounter()

        let flash = client(middlewares: [counter]) { _ in
            .failure(URLError(.timedOut))
        }

        let request = FlashRequest.get(
            host: "example.com",
            path: "get",
            retryPolicy: .delay(unit: 0.001, count: 0, maxCount: 2)
        )

        do {
            _ = try await flash.send(request)
            Issue.record("Expected the timeout to be thrown")
        } catch let error as URLError {
            #expect(error.code == .timedOut)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        #expect(StubURLProtocol.hits == 3)
        #expect(counter.requestCount == 3)
    }

    @Test func cancellationIsNotRetried() async {
        let flash = client { _ in
            .failure(URLError(.cancelled))
        }

        let request = FlashRequest.get(
            host: "example.com",
            path: "/",
            retryPolicy: .standard
        )

        do {
            _ = try await flash.send(request)
            Issue.record("Expected cancellation to be thrown")
        } catch let error as URLError {
            #expect(error.code == .cancelled)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        #expect(StubURLProtocol.hits == 1)
    }

    @Test func httpStatusIsReturnedWithoutRetry() async throws {
        let counter = RequestCounter()

        let flash = client(middlewares: [counter]) { request in
            #expect(request.value(forHTTPHeaderField: "X-Attempt") == "1")
            return .success(.init(statusCode: 503, body: Data("busy".utf8)))
        }

        let response = try await flash.send(
            FlashRequest.get(
                host: "example.com",
                path: "/",
                retryPolicy: .delay(unit: 0.001, count: 0, maxCount: 3)
            )
        )

        #expect(response.statusCode == 503)
        #expect(response.request.headerValue(named: "X-Attempt") == "1")
        #expect(StubURLProtocol.hits == 1)
        #expect(counter.requestCount == 1)
    }

    @Test func middlewareRetryStopsWhenThePolicyIsExhausted() async {
        let flash = client(middlewares: [RetryServerErrors()]) { _ in
            .success(.init(statusCode: 500))
        }

        let request = FlashRequest.get(
            host: "example.com",
            path: "/",
            retryPolicy: .exponentialDelay(unit: 0.001, count: 0, maxCount: 2)
        )

        await #expect(throws: FlashError.retriesExhausted) {
            try await flash.send(request)
        }

        #expect(StubURLProtocol.hits == 3)
    }

    @Test func middlewareRetryWithoutAPolicyFailsImmediately() async {
        let flash = client(middlewares: [RetryServerErrors()]) { _ in
            .success(.init(statusCode: 500))
        }

        await #expect(throws: FlashError.retriesExhausted) {
            try await flash.send(FlashRequest.get(host: "example.com", path: "/"))
        }

        #expect(StubURLProtocol.hits == 1)
    }

    @Test func middlewareErrorsAreNotRetried() async {
        let flash = client(middlewares: [ThrowingMiddleware()]) { _ in
            .success(.init(statusCode: 200))
        }

        let request = FlashRequest.get(
            host: "example.com",
            path: "/",
            retryPolicy: .delay(unit: 0.001, count: 0, maxCount: 3)
        )

        await #expect(throws: ThrowingMiddleware.Boom.self) {
            try await flash.send(request)
        }

        #expect(StubURLProtocol.hits == 1)
    }
}
