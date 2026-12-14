import Foundation

/// One HTTP header field, used on both requests and responses.
public struct FlashHeaderField: Sendable {
    /// Field name as supplied by the caller or the server. Lookup is case-insensitive; this value
    /// keeps the original casing.
    public var name: String

    /// Field value.
    public var value: String

    /// Creates a header field.
    public init(name: String, value: String) {
        self.name = name
        self.value = value
    }
}

extension [FlashHeaderField] {
    /// Every value whose name matches `name`, ignoring ASCII case. Order follows the header list.
    /// Repeated names stay repeated so fields such as `Set-Cookie` are not collapsed.
    func values(named name: String) -> [String] {
        compactMap { field in
            field.name.caseInsensitiveCompare(name) == .orderedSame ? field.value : nil
        }
    }

    func contains(name: String) -> Bool {
        contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }
}

extension FlashHeaderField {
    /// Builds header fields from `HTTPURLResponse.allHeaderFields`.
    ///
    /// Names that are not strings are dropped. Values may be `String` or `NSNumber` (historically
    /// used for some numeric headers); anything else is dropped. This does not trap: the
    /// dictionary is produced outside Flash and is not guaranteed to be `[String: String]`.
    static func parsed(from headerFields: [AnyHashable: Any]) -> [FlashHeaderField] {
        headerFields.compactMap { name, value in
            guard let name = name as? String,
                  let value = stringValue(of: value)
            else {
                return nil
            }

            return .init(name: name, value: value)
        }
    }

    private static func stringValue(of value: Any) -> String? {
        switch value {
        case let string as String:
            string
        case let number as NSNumber:
            number.stringValue
        default:
            nil
        }
    }
}
