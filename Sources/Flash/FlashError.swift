public import Foundation

/// A failure produced by Flash before or after the transfer, distinct from `URLError`.
public enum FlashError: Error, Equatable, Sendable {
    /// `scheme`, `host`, and `path` did not form a URL that can be requested.
    case invalidURL

    /// `timeoutInterval` was not a finite number of seconds greater than zero.
    case invalidTimeout(TimeInterval)

    /// The retry policy cannot be executed.
    ///
    /// `seconds` must be finite and greater than zero, and `retries` must be from zero through
    /// ``FlashRequest/RetryPolicy/maximumCount``. A delay that does not fit in `UInt64`
    /// nanoseconds fails the same way.
    case invalidRetryPolicy

    /// ``FlashResponse/validate(statusCodes:)`` rejected this status. `body` is the raw payload,
    /// so the caller can still log or decode an error document.
    case unacceptableStatus(code: Int, body: Data)

    /// A response middleware asked to retry, but the request has no retry policy or has already
    /// used every retry that policy allows.
    case retriesExhausted
}

extension FlashError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            "The request scheme, host, and path did not form a valid URL."
        case .invalidTimeout(let timeoutInterval):
            "The timeout interval \(timeoutInterval) must be a finite number of seconds greater than zero."
        case .invalidRetryPolicy:
            "The retry policy needs a positive finite interval in seconds and a retry count from zero through \(FlashRequest.RetryPolicy.maximumCount)."
        case .unacceptableStatus(let code, _):
            "The response status \(code) was not acceptable."
        case .retriesExhausted:
            "The request used every retry allowed by its retry policy."
        }
    }
}
