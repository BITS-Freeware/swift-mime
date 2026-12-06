/// A structured message-ID header value (RFC 5322 section 3.6.2).
///
/// `raw` is the original field value; `id` is the trimmed message-id.
public struct MessageIDHeader: Sendable, Equatable {
  public let id: String
  public let raw: String

  public init(id: String, raw: String) {
    self.id = id
    self.raw = raw
  }
}

/// Errors thrown while parsing a message-ID header.
public enum MessageIDError: Error, Equatable, Sendable {
  case invalid
}

public enum MessageIDHeaderParser {
  /// Parse a single message-id (e.g. `Message-ID` or `In-Reply-To`).
  public static func parse(_ value: String) throws -> MessageIDHeader {
    let trimmed = trimWSP(value)
    guard isValidMessageID(trimmed) else { throw MessageIDError.invalid }
    return MessageIDHeader(id: trimmed, raw: value)
  }

  /// Parse a `References` header, which is a space-separated list of
  /// message-ids (RFC 5322 section 3.6.4).
  public static func parseReferences(_ value: String) throws -> [MessageIDHeader] {
    var out: [MessageIDHeader] = []
    for token in value.split(whereSeparator: { $0 == " " || $0 == "\t" }) {
      let t = String(token)
      guard isValidMessageID(t) else { throw MessageIDError.invalid }
      out.append(MessageIDHeader(id: t, raw: t))
    }
    return out
  }

  /// A message-id is `<left@right>` where left and right are non-empty and
  /// contain no whitespace or `<>`. Lenient: we accept any non-empty left and
  /// right separated by a single `@`, wrapped in angle brackets.
  private static func isValidMessageID(_ s: String) -> Bool {
    guard s.count >= 3, s.hasPrefix("<"), s.hasSuffix(">") else { return false }
    let inner = String(s.dropFirst().dropLast())
    guard let at = inner.lastIndex(of: "@") else { return false }
    let left = inner[inner.startIndex..<at]
    let right = inner[inner.index(after: at)...]
    guard !left.isEmpty, !right.isEmpty else { return false }
    for ch in inner where ch == " " || ch == "\t" || ch == "<" || ch == ">" {
      return false
    }
    return true
  }

  private static func trimWSP(_ s: String) -> String {
    var i = s.startIndex
    var j = s.endIndex
    while i < j, s[i] == " " || s[i] == "\t" { i = s.index(after: i) }
    while j > i {
      let prev = s.index(before: j)
      if s[prev] == " " || s[prev] == "\t" { j = prev } else { break }
    }
    return String(s[i..<j])
  }
}
