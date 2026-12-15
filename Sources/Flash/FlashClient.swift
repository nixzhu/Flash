public import Foundation
#if canImport(FoundationNetworking)
public import FoundationNetworking
#endif

/// Sends ``FlashRequest`` values with `URLSession`.
///
/// One attempt runs every request middleware, performs the transfer, then runs every response
/// middleware. The session still applies its own cookies, cache, redirects, TLS, and
/// `httpAdditionalHeaders`.
///
/// Only transport failures that may succeed on another try are retried (timeouts, dropped
/// connections, DNS failures, and similar `URLError`s). Cancellation, an invalid URL, a bad
/// timeout, an invalid retry policy, and errors thrown by middleware propagate immediately.
/// Status codes are not failures; every completed HTTP response is returned.
///
/// ``FlashMiddleware/interceptResponse(_:retry:)``'s `retry` closure is separate from that loop.
/// It waits for the policy on the request passed to ``send(_:)``, spends one retry, and runs the
/// pipeline again. It throws ``FlashError/retriesExhausted`` when the budget is gone.
public struct FlashClient: Sendable {
    private let session: URLSession
    private let middlewares: [any FlashMiddleware]

    /// Creates a client.
    /// - Parameters:
    ///   - session: Session that performs transfers. Defaults to `.shared`.
    ///   - middlewares: Run in order before the transfer, then in the same order afterward.
    public init(
        session: URLSession = .shared,
        middlewares: [any FlashMiddleware] = []
    ) {
        self.session = session
        self.middlewares = middlewares
    }

    /// Sends `request` and returns the HTTP response.
    ///
    /// Throws ``FlashError`` when the request is malformed or a middleware asks to retry past its
    /// policy. Throws `URLError` (and `CancellationError`) from the session or from cancellation.
    public func send(_ request: FlashRequest) async throws -> FlashResponse {
        try request.validateRetryPolicy()
        return try await sendAttempting(request)
    }

    /// Transport retries loop here so a large `maxCount` does not grow the stack.
    ///
    /// Response-middleware `retry` is intentionally outside the `catch`: a nested attempt that
    /// fails must not be charged against this attempt's still-unadvanced policy, or one failure
    /// could restart the budget.
    private func sendAttempting(_ request: FlashRequest) async throws -> FlashResponse {
        var attempt = request

        while true {
            try Task.checkCancellation()

            let response: FlashResponse

            do {
                let prepared = try await interceptRequests(attempt)
                response = try await load(prepared)
            } catch {
                guard Self.isRetryableTransportError(error),
                      let next = attempt.nextRetry()
                else {
                    throw error
                }

                try await Task.sleep(nanoseconds: attempt.retryDelayNanoseconds())
                attempt = next
                continue
            }

            return try await interceptResponses(of: response, retrying: attempt)
        }
    }

    private func interceptRequests(_ request: FlashRequest) async throws -> FlashRequest {
        var request = request

        for middleware in middlewares {
            request = try await middleware.interceptRequest(request)
        }

        return request
    }

    private func interceptResponses(
        of response: FlashResponse,
        retrying request: FlashRequest
    ) async throws -> FlashResponse {
        var response = response

        for middleware in middlewares {
            let retrySource = request

            response = try await middleware.interceptResponse(response) {
                guard let next = retrySource.nextRetry() else {
                    throw FlashError.retriesExhausted
                }

                try await Task.sleep(nanoseconds: retrySource.retryDelayNanoseconds())
                return try await sendAttempting(next)
            }
        }

        return response
    }

    private func load(_ request: FlashRequest) async throws -> FlashResponse {
        let urlRequest = try request.urlRequest
        let (data, urlResponse) = try await session.data(for: urlRequest)

        guard let httpURLResponse = urlResponse as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return .init(
            request: request,
            statusCode: httpURLResponse.statusCode,
            headerFields: FlashHeaderField.parsed(from: httpURLResponse.allHeaderFields),
            body: data
        )
    }

    /// Allow-list rather than "retry everything". Cancellation, bad URLs, authentication
    /// cancellations, and filesystem errors will not start working because we asked again.
    /// Middleware errors are not `URLError`s, so they are not retried either; a status-based
    /// retry goes through the `retry` closure, which is bounded by the policy.
    private static let retryableURLErrorCodes: Set<URLError.Code> = [
        .timedOut,
        .cannotFindHost,
        .cannotConnectToHost,
        .networkConnectionLost,
        .dnsLookupFailed,
        .resourceUnavailable,
        .notConnectedToInternet,
        .cannotLoadFromNetwork,
        .secureConnectionFailed,
        .backgroundSessionWasDisconnected,
        .badServerResponse,
        .cannotParseResponse,
    ]

    private static func isRetryableTransportError(_ error: any Error) -> Bool {
        guard let urlError = error as? URLError else { return false }

        return retryableURLErrorCodes.contains(urlError.code)
    }
}
