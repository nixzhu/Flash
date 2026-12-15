public import Foundation
#if canImport(FoundationNetworking)
public import FoundationNetworking
#endif

/// An HTTP request described independently of `URLRequest`.
///
/// Build one with ``init(method:scheme:host:path:query:headerFields:body:timeoutInterval:retryPolicy:)``
/// or with ``get(scheme:host:path:query:headerFields:timeoutInterval:retryPolicy:)`` and the matching
/// method for `POST`, `PUT`, `PATCH`, and `DELETE`. Properties stay mutable so middleware can add
/// headers or replace the body before the transfer.
public struct FlashRequest: Sendable {
    /// HTTP method. Factories set this; middleware can still change it.
    public var method: Method

    /// URL scheme, usually `https`. An empty scheme fails when the URL is built.
    public var scheme: String

    /// URL host. An empty host fails when the URL is built. Do not include the scheme or a path.
    public var host: String

    /// URL path. A missing leading `/` is added when the URL is built; the stored value is left
    /// as the caller wrote it. An empty path requests the host with no path component.
    public var path: String

    /// Query items. Nil values are omitted, and the URL lists the remaining keys in sorted order.
    public var query: Query

    /// Header fields, sent in this order. The same name may appear more than once.
    public var headerFields: [FlashHeaderField]

    /// Raw body. `GET` and `DELETE` factories leave this `nil`. A middleware that sets it will
    /// still have those bytes uploaded.
    public var body: Data?

    /// Per-request timeout in seconds passed to `URLRequest`. Must be finite and greater than zero
    /// by the time the URL is built. The session's own timeouts still apply on top of this.
    public var timeoutInterval: TimeInterval

    /// When set, transport failures that may succeed later are retried. See ``RetryPolicy``.
    ///
    /// The counter on the request passed to ``FlashClient/send(_:)`` is the one that advances.
    /// Replacing this property inside request middleware does not reset that counter.
    public var retryPolicy: RetryPolicy?

    /// Retries already performed for the request passed to ``FlashClient/send(_:)``. Starts at
    /// zero. Middleware that builds a fresh request does not change the counter `send` advances.
    var retriesPerformed = 0

    /// Creates a request.
    ///
    /// The timeout, URL, and retry policy are checked when the request is sent, so this
    /// initializer and the `GET` and `DELETE` factories can stay non-throwing. A raw `body` does
    /// not add `Content-Type`; the JSON factories do that when they encode a body.
    public init(
        method: Method,
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        body: Data? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) {
        self.method = method
        self.scheme = scheme
        self.host = host
        self.path = path
        self.query = query
        self.headerFields = headerFields
        self.body = body
        self.timeoutInterval = timeoutInterval
        self.retryPolicy = retryPolicy
    }
}

extension FlashRequest {
    /// `GET` with no body.
    public static func get(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) -> Self {
        .init(
            method: .get,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `POST`. A non-nil JSON body is encoded and `Content-Type: application/json` is added when
    /// the caller has not already set that field. A nil body sends neither bytes nor that header.
    public static func post(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .post,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.dictionary,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `POST` whose JSON body is an array. See the dictionary overload for header behavior.
    public static func post(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .post,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.array,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `PUT`. JSON encoding and `Content-Type` match the `POST` dictionary overload.
    public static func put(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .put,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.dictionary,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `PUT` whose JSON body is an array.
    public static func put(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .put,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.array,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `PATCH`. JSON encoding and `Content-Type` match the `POST` dictionary overload.
    public static func patch(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .patch,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.dictionary,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `PATCH` whose JSON body is an array.
    public static func patch(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .patch,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            jsonObject: jsonBody?.array,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// `DELETE` with no body.
    public static func delete(
        scheme: String = "https",
        host: String,
        path: String,
        query: Query = [:],
        headerFields: [FlashHeaderField] = [],
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) -> Self {
        .init(
            method: .delete,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: headerFields,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// The first value of `name`, compared without regard to case.
    public func headerValue(for name: String) -> String? {
        headerFields.values(for: name).first
    }

    /// Every value of `name`, compared without regard to case.
    public func headerValues(for name: String) -> [String] {
        headerFields.values(for: name)
    }
}

extension FlashRequest {
    /// HTTP method. The raw value is the token written on the request line.
    public enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
    }
}

extension FlashRequest {
    /// Query items that drop nil values, so a call site can pass optional strings directly.
    ///
    /// In a dictionary literal, a later entry replaces an earlier one with the same key. A later
    /// nil removes that key.
    public struct Query: ExpressibleByDictionaryLiteral, Sendable {
        public typealias Key = String
        public typealias Value = (any CustomStringConvertible & Sendable)?

        /// Items that will be written onto the URL. Nil entries never appear here.
        public var dictionary: [Key: any CustomStringConvertible & Sendable]

        public init(_ dictionary: [Key: Value]) {
            self.dictionary = dictionary.compactMapValues { $0 }
        }

        public init(dictionaryLiteral elements: (Key, Value)...) {
            var dictionary: [Key: any CustomStringConvertible & Sendable] = [:]

            for (key, value) in elements {
                if let value {
                    dictionary[key] = value
                } else {
                    dictionary.removeValue(forKey: key)
                }
            }

            self.dictionary = dictionary
        }
    }
}

extension FlashRequest {
    /// A JSON dictionary that drops nil values one level down. Nested dictionaries are not walked.
    ///
    /// Values must be types `JSONSerialization` accepts (`String`, numbers, `Bool`, arrays,
    /// dictionaries, and `NSNull`). Anything else fails when the request is created. The type is
    /// intentionally not `Sendable`: it only exists long enough to be encoded into `Data`.
    public struct JSONDictionary: ExpressibleByDictionaryLiteral {
        public typealias Key = String
        public typealias Value = Any?

        /// Entries that will be encoded. Nil entries never appear here.
        public var dictionary: [Key: Any]

        public init(_ dictionary: [Key: Value]) {
            self.dictionary = dictionary.compactMapValues { $0 }
        }

        public init(dictionaryLiteral elements: (Key, Value)...) {
            var dictionary: [Key: Any] = [:]

            for (key, value) in elements {
                if let value {
                    dictionary[key] = value
                } else {
                    dictionary.removeValue(forKey: key)
                }
            }

            self.dictionary = dictionary
        }
    }

    /// A JSON array that drops nil elements. Nested containers are not walked.
    public struct JSONArray: ExpressibleByArrayLiteral {
        public typealias ArrayLiteralElement = Any?

        /// Elements that will be encoded. Nil entries never appear here.
        public var array: [Any]

        public init(_ array: [ArrayLiteralElement]) {
            self.array = array.compactMap { $0 }
        }

        public init(arrayLiteral elements: ArrayLiteralElement...) {
            array = elements.compactMap { $0 }
        }
    }
}

extension FlashRequest {
    /// How long to wait, and how many times to retry, after a retryable transport failure.
    ///
    /// ``delay(seconds:retries:)`` waits `seconds` before every retry.
    /// ``exponentialDelay(seconds:retries:)`` waits `seconds` before the first retry, then twice
    /// that, then twice that again. `retries` is how many retries are allowed, so a request is
    /// attempted `retries + 1` times. `retries` cannot exceed ``maximumCount``. That ceiling sits
    /// just above ``standard``; further attempts belong in the caller's own loop. ``standard``
    /// uses 3.
    ///
    /// The number of retries already performed is stored on the request and starts at zero. It is
    /// not part of this value. The counter on the request passed to ``FlashClient/send(_:)`` is
    /// the one that advances. Replacing ``FlashRequest/retryPolicy`` inside request middleware
    /// does not reset that counter.
    public struct RetryPolicy: Sendable, Equatable {
        enum Kind: Sendable, Equatable {
            case delay(TimeInterval)
            case exponential(TimeInterval)
        }

        var kind: Kind

        /// How many retries this policy allows.
        var maximumRetries: Int

        /// Fixed wait of `seconds` before each retry. `retries` is how many retries are allowed.
        public static func delay(seconds: TimeInterval, retries: Int) -> Self {
            .init(kind: .delay(seconds), maximumRetries: retries)
        }

        /// Exponential wait. The first retry waits `seconds`, the next twice that, then twice
        /// that again. `retries` is how many retries are allowed.
        public static func exponentialDelay(seconds: TimeInterval, retries: Int) -> Self {
            .init(kind: .exponential(seconds), maximumRetries: retries)
        }

        /// Largest `retries` ``FlashClient`` will accept. ``standard`` uses 3.
        public static let maximumCount = 5

        /// Exponential backoff that waits 2s, then 4s, then 8s.
        public static let standard = exponentialDelay(seconds: 2, retries: 3)

        var seconds: TimeInterval {
            switch kind {
            case .delay(let seconds), .exponential(let seconds):
                seconds
            }
        }

        var isValid: Bool {
            seconds.isFinite
                && seconds > 0
                && maximumRetries >= 0
                && maximumRetries <= Self.maximumCount
        }

        /// Nanoseconds to sleep before the retry this policy is about to perform.
        ///
        /// `count` is the number of retries already finished. A fixed delay ignores it. An
        /// exponential delay doubles `seconds` once per finished retry. Throws when the policy
        /// is invalid or the product does not fit in `UInt64` — converting that `Double` with
        /// `UInt64.init` would trap.
        func delayNanoseconds(afterRetriesPerformed count: Int) throws -> UInt64 {
            let seconds = try delaySeconds(afterRetriesPerformed: count)
            let nanoseconds = seconds * 1_000_000_000

            guard nanoseconds.isFinite, nanoseconds >= 1, nanoseconds < Double(UInt64.max) else {
                throw FlashError.invalidRetryPolicy
            }

            return UInt64(nanoseconds)
        }

        private func delaySeconds(afterRetriesPerformed count: Int) throws -> TimeInterval {
            guard isValid else { throw FlashError.invalidRetryPolicy }

            switch kind {
            case .delay(let seconds):
                return seconds
            case .exponential(let seconds):
                var multiplier = 1.0

                for _ in 0..<count {
                    guard multiplier <= Double.greatestFiniteMagnitude / 2 else {
                        throw FlashError.invalidRetryPolicy
                    }

                    multiplier *= 2
                }

                let delay = seconds * multiplier

                guard delay.isFinite else {
                    throw FlashError.invalidRetryPolicy
                }

                return delay
            }
        }
    }
}

extension FlashRequest {
    func validateRetryPolicy() throws {
        if let retryPolicy, !retryPolicy.isValid {
            throw FlashError.invalidRetryPolicy
        }
    }

    /// The next attempt, or `nil` when there is no policy or every retry has been used.
    func nextRetry() -> FlashRequest? {
        guard let retryPolicy, retryPolicy.isValid else { return nil }
        guard retriesPerformed < retryPolicy.maximumRetries else { return nil }

        var request = self
        request.retriesPerformed += 1
        return request
    }

    func retryDelayNanoseconds() throws -> UInt64 {
        guard let retryPolicy else { throw FlashError.retriesExhausted }

        return try retryPolicy.delayNanoseconds(afterRetriesPerformed: retriesPerformed)
    }

    var urlRequest: URLRequest {
        get throws {
            guard timeoutInterval.isFinite, timeoutInterval > 0 else {
                throw FlashError.invalidTimeout(timeoutInterval)
            }
            guard !scheme.isEmpty, !host.isEmpty else {
                throw FlashError.invalidURL
            }

            var urlComponents = URLComponents()
            urlComponents.scheme = scheme
            urlComponents.host = host
            // `URLComponents` yields nil for a non-empty path that does not start with `/`.
            urlComponents.path = path.isEmpty || path.hasPrefix("/") ? path : "/" + path

            let queryItems = query.dictionary
                .sorted { $0.key < $1.key }
                .map { key, value in
                    URLQueryItem(name: key, value: value.description)
                }

            if !queryItems.isEmpty {
                urlComponents.queryItems = queryItems
            }

            guard let url = urlComponents.url else {
                throw FlashError.invalidURL
            }

            var urlRequest = URLRequest(url: url, timeoutInterval: timeoutInterval)
            urlRequest.httpMethod = method.rawValue

            for headerField in headerFields {
                urlRequest.addValue(headerField.value, forHTTPHeaderField: headerField.name)
            }

            urlRequest.httpBody = body
            return urlRequest
        }
    }

    private static func json(
        method: Method,
        scheme: String,
        host: String,
        path: String,
        query: Query,
        headerFields: [FlashHeaderField],
        jsonObject: Any?,
        timeoutInterval: TimeInterval,
        retryPolicy: RetryPolicy?
    ) throws -> Self {
        let body = try jsonObject.map { object in
            try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        }

        return .init(
            method: method,
            scheme: scheme,
            host: host,
            path: path,
            query: query,
            headerFields: jsonHeaders(headerFields, hasBody: body != nil),
            body: body,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// Adds `Content-Type: application/json` only when there is a body and the caller did not
    /// already name that field, in any casing.
    private static func jsonHeaders(
        _ headerFields: [FlashHeaderField],
        hasBody: Bool
    ) -> [FlashHeaderField] {
        guard hasBody,
              !headerFields.contains(name: "Content-Type")
        else {
            return headerFields
        }

        return headerFields + [.init(name: "Content-Type", value: "application/json")]
    }
}
