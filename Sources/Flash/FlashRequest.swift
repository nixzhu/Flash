public import Foundation
#if canImport(FoundationNetworking)
public import FoundationNetworking
#endif

/// An HTTP request described independently of `URLRequest`.
///
/// Build one with ``get(scheme:host:path:queries:headerFields:timeoutInterval:retryPolicy:)`` or the
/// matching method for `POST`, `PUT`, `PATCH`, and `DELETE`. Properties stay mutable so middleware
/// can add headers or replace the body before the transfer.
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
    public var queries: QueryDictionary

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

    /// Creates a request. Validation of the timeout, URL, and retry policy happens when the
    /// request is sent, so `GET` and `DELETE` factories can stay non-throwing.
    private init(
        method: Method,
        scheme: String,
        host: String,
        path: String,
        queries: QueryDictionary,
        headerFields: [FlashHeaderField],
        body: Data?,
        timeoutInterval: TimeInterval,
        retryPolicy: RetryPolicy?
    ) {
        self.method = method
        self.scheme = scheme
        self.host = host
        self.path = path
        self.queries = queries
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) -> Self {
        make(
            method: .get,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
            headerFields: headerFields,
            body: nil,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .post,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .post,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .put,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .put,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyDictionary? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .patch,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        jsonBody: JSONBodyArray? = nil,
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) throws -> Self {
        try json(
            method: .patch,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
        queries: QueryDictionary = [:],
        headerFields: [FlashHeaderField] = [],
        timeoutInterval: TimeInterval = 15,
        retryPolicy: RetryPolicy? = nil
    ) -> Self {
        make(
            method: .delete,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
            headerFields: headerFields,
            body: nil,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    /// The first value of `name`, compared without regard to case.
    public func headerValue(named name: String) -> String? {
        headerFields.values(named: name).first
    }

    /// Every value of `name`, compared without regard to case.
    public func headerValues(named name: String) -> [String] {
        headerFields.values(named: name)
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
    public struct QueryDictionary: ExpressibleByDictionaryLiteral, Sendable {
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
    /// A JSON object that drops nil values one level down. Nested dictionaries are not walked.
    ///
    /// Values must be types `JSONSerialization` accepts (`String`, numbers, `Bool`, arrays,
    /// dictionaries, and `NSNull`). Anything else fails when the request is created. The type is
    /// intentionally not `Sendable`: it only exists long enough to be encoded into `Data`.
    public struct JSONBodyDictionary: ExpressibleByDictionaryLiteral {
        public typealias Key = String
        public typealias Value = Any?

        /// Object members that will be encoded. Nil entries never appear here.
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
    public struct JSONBodyArray: ExpressibleByArrayLiteral {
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
    /// How to wait and when to stop after a retryable transport failure.
    ///
    /// `count` is the number of retries already performed and starts at `0`. `maxCount` is the
    /// maximum number of retries, so a request is attempted `maxCount + 1` times. `maxCount` cannot
    /// exceed ``maximumCount``. That ceiling sits just above ``standard``; further attempts belong
    /// in the caller's own loop. ``standard`` uses 3.
    ///
    /// ``delay(unit:count:maxCount:)`` waits `unit` seconds every time. `count` only tracks how
    /// many retries have already run; it does not stretch the wait.
    ///
    /// ``exponentialDelay(unit:count:maxCount:)`` waits `unit * 2^count` seconds. The first retry
    /// (`count == 0`) waits `unit`, the next `unit * 2`, then `unit * 4`.
    public enum RetryPolicy: Sendable, Equatable {
        /// Fixed wait of `unit` seconds before each retry.
        case delay(unit: TimeInterval, count: Int, maxCount: Int)

        /// Exponential wait of `unit * 2^count` seconds before the next retry.
        case exponentialDelay(unit: TimeInterval, count: Int, maxCount: Int)

        /// Largest `maxCount` ``FlashClient`` will accept. ``standard`` uses 3.
        public static let maximumCount = 5

        /// Exponential backoff that waits 2s, then 4s, then 8s.
        public static var standard: Self {
            .exponentialDelay(unit: 2, count: 0, maxCount: 3)
        }

        var isValid: Bool {
            switch self {
            case .delay(let unit, let count, let maxCount),
                 .exponentialDelay(let unit, let count, let maxCount):
                unit.isFinite
                    && unit > 0
                    && count >= 0
                    && maxCount >= count
                    && maxCount <= Self.maximumCount
            }
        }

        /// Nanoseconds to sleep before the retry this policy is about to perform.
        ///
        /// Uses the current `count` (retries already finished). Throws when the policy is invalid
        /// or the product does not fit in `UInt64` — converting that `Double` with `UInt64.init`
        /// would trap.
        func delayNanoseconds() throws -> UInt64 {
            let seconds = try delaySeconds()
            let nanoseconds = seconds * 1_000_000_000

            guard nanoseconds.isFinite, nanoseconds >= 1, nanoseconds < Double(UInt64.max) else {
                throw FlashError.invalidRetryPolicy
            }

            return UInt64(nanoseconds)
        }

        private func delaySeconds() throws -> TimeInterval {
            switch self {
            case .delay(let unit, _, _):
                guard isValid else { throw FlashError.invalidRetryPolicy }

                return unit
            case .exponentialDelay(let unit, let count, _):
                guard isValid else { throw FlashError.invalidRetryPolicy }

                var multiplier = 1.0

                for _ in 0..<count {
                    guard multiplier <= Double.greatestFiniteMagnitude / 2 else {
                        throw FlashError.invalidRetryPolicy
                    }

                    multiplier *= 2
                }

                let seconds = unit * multiplier

                guard seconds.isFinite else {
                    throw FlashError.invalidRetryPolicy
                }

                return seconds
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

    /// The next attempt, or `nil` when there is no policy or `count` has reached `maxCount`.
    func nextRetry() -> FlashRequest? {
        guard let retryPolicy, retryPolicy.isValid else { return nil }

        switch retryPolicy {
        case .delay(let unit, let count, let maxCount):
            guard count < maxCount else { return nil }

            var request = self
            request.retryPolicy = .delay(unit: unit, count: count + 1, maxCount: maxCount)
            return request
        case .exponentialDelay(let unit, let count, let maxCount):
            guard count < maxCount else { return nil }

            var request = self
            request.retryPolicy = .exponentialDelay(
                unit: unit,
                count: count + 1,
                maxCount: maxCount
            )
            return request
        }
    }

    func retryDelayNanoseconds() throws -> UInt64 {
        guard let retryPolicy else { throw FlashError.retriesExhausted }

        return try retryPolicy.delayNanoseconds()
    }

    var urlRequest: URLRequest {
        get throws {
            guard timeoutInterval.isFinite,
                  timeoutInterval > 0
            else {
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

            let queryItems = queries.dictionary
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

    private static func make(
        method: Method,
        scheme: String,
        host: String,
        path: String,
        queries: QueryDictionary,
        headerFields: [FlashHeaderField],
        body: Data?,
        timeoutInterval: TimeInterval,
        retryPolicy: RetryPolicy?
    ) -> Self {
        .init(
            method: method,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
            headerFields: headerFields,
            body: body,
            timeoutInterval: timeoutInterval,
            retryPolicy: retryPolicy
        )
    }

    private static func json(
        method: Method,
        scheme: String,
        host: String,
        path: String,
        queries: QueryDictionary,
        headerFields: [FlashHeaderField],
        jsonObject: Any?,
        timeoutInterval: TimeInterval,
        retryPolicy: RetryPolicy?
    ) throws -> Self {
        let body = try jsonObject.map { object in
            try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        }

        return make(
            method: method,
            scheme: scheme,
            host: host,
            path: path,
            queries: queries,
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
