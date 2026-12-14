public import Foundation

/// The result of one transfer that produced an HTTP response.
///
/// A completed transfer is returned for every status code, including 404 and 500. Check
/// ``statusCode``, ``isSuccess``, or ``validate(statusCodes:)`` before treating `body` as the
/// success document.
public struct FlashResponse: Sendable {
    /// The request after request middlewares ran. Its headers and URL parts are the ones that
    /// were sent, not necessarily the value originally passed to ``FlashClient/send(_:)``.
    public var request: FlashRequest

    /// HTTP status code from the response.
    public var statusCode: Int

    /// Header fields in the order reported by `URLSession`. Names are not normalized.
    public var headerFields: [FlashHeaderField]

    /// Raw response body. Empty when the server sent no bytes.
    public var body: Data

    /// Creates a response. Useful in tests and in middlewares that replace the body.
    public init(
        request: FlashRequest,
        statusCode: Int,
        headerFields: [FlashHeaderField],
        body: Data
    ) {
        self.request = request
        self.statusCode = statusCode
        self.headerFields = headerFields
        self.body = body
    }

    /// `true` when `statusCode` is in `200..<300`.
    public var isSuccess: Bool {
        (200..<300).contains(statusCode)
    }

    /// The first value of `name`, compared without regard to case.
    public func headerValue(named name: String) -> String? {
        headerFields.values(named: name).first
    }

    /// Every value of `name`, compared without regard to case.
    public func headerValues(named name: String) -> [String] {
        headerFields.values(named: name)
    }

    /// Returns this response when `statusCode` is in `200..<300`.
    ///
    /// On failure the error carries the status and the raw body.
    @discardableResult
    public func validate() throws -> Self {
        try validate(statusCodes: 200..<300)
    }

    /// Returns this response when `statusCode` is contained in `statusCodes`.
    @discardableResult
    public func validate(statusCodes: some Sequence<Int>) throws -> Self {
        guard statusCodes.contains(statusCode) else {
            throw FlashError.unacceptableStatus(code: statusCode, body: body)
        }

        return self
    }
}
