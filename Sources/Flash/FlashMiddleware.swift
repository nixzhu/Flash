/// Transforms a request before it is sent, or a response before it is returned.
///
/// Request middlewares run in array order. Response middlewares then run in that same order.
/// A later response middleware sees the response returned by the earlier one.
///
/// The `retry` closure waits for the request's retry policy, counts as one retry, and runs the
/// whole pipeline again, including request middlewares. It throws ``FlashError/retriesExhausted``
/// when the request has no policy or `maxCount` is already reached. HTTP status codes do not
/// retry on their own; call `retry` only for statuses that are worth another attempt.
public protocol FlashMiddleware: Sendable {
    /// Returns the request to send. The default implementation returns `request` unchanged.
    func interceptRequest(_ request: FlashRequest) async throws -> FlashRequest

    /// Returns the response to hand to the next middleware.
    ///
    /// `retry` performs one additional attempt of the request that produced `response`.
    ///
    /// `retry` is `@concurrent` so the requirement stays an ordinary async closure.
    ///
    /// This target enables `NonisolatedNonsendingByDefault`. Without `@concurrent`, that feature
    /// records the parameter as `nonisolated(nonsending)`. A conformer built without the feature
    /// then fails to witness the requirement, and this default would silently discard the method
    /// the conformer wrote.
    func interceptResponse(
        _ response: FlashResponse,
        retry: @concurrent () async throws -> FlashResponse
    ) async throws -> FlashResponse
}

extension FlashMiddleware {
    public func interceptRequest(_ request: FlashRequest) async throws -> FlashRequest {
        request
    }

    public func interceptResponse(
        _ response: FlashResponse,
        retry: @concurrent () async throws -> FlashResponse
    ) async throws -> FlashResponse {
        response
    }
}
