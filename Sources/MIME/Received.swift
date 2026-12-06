import Foundation

/// A structured `Received` header value (RFC 5322 section 3.6.7).
///
/// Grammar: `received = [from] [by] [with] [id] date-time`. The `id` value is
/// free text and may contain spaces; the date is always the trailing
/// date-time.
public struct ReceivedHeader: Sendable, Equatable {
  public let from: String?
  public let by: String?
  public let with: String?
  public let id: String?
  public let date: DateHeader
  public let raw: String

  public init(
    from: String?, by: String?, with: String?, id: String?,
    date: DateHeader, raw: String
  ) {
    self.from = from
    self.by = by
    self.with = with
    self.id = id
    self.date = date
    self.raw = raw
  }
}

public enum ReceivedError: Error, Equatable, Sendable {
  case invalid
}

public enum ReceivedHeaderParser {
  public static func parse(_ value: String) throws -> ReceivedHeader {
    let cleaned = stripComments(value)
    let tokens = cleaned.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
    guard !tokens.isEmpty else { throw ReceivedError.invalid }

    // Find the earliest index from which the suffix parses as a date-time.
    var dateIdx = tokens.count
    for i in 0..<tokens.count {
      let suffix = tokens[i...].joined(separator: " ")
      if (try? DateHeaderParser.parse(suffix)) != nil {
        dateIdx = i
        break
      }
    }
    guard dateIdx < tokens.count else { throw ReceivedError.invalid }

    let dateStr = tokens[dateIdx...].joined(separator: " ")
    let date = try DateHeaderParser.parse(dateStr)

    var from: String?
    var by: String?
    var with: String?
    var id: String?
    var i = 0
    while i < dateIdx {
      let token = tokens[i].lowercased()
      switch token {
      case "from":
        guard i + 1 < dateIdx else { throw ReceivedError.invalid }
        from = stripSemicolon(tokens[i + 1])
        i += 2
      case "by":
        guard i + 1 < dateIdx else { throw ReceivedError.invalid }
        by = stripSemicolon(tokens[i + 1])
        i += 2
      case "with":
        guard i + 1 < dateIdx else { throw ReceivedError.invalid }
        with = stripSemicolon(tokens[i + 1])
        i += 2
      case "id":
        let rawID = tokens[(i + 1)..<dateIdx].joined(separator: " ")
        id =
          rawID.hasSuffix(";")
          ? String(rawID.dropLast()).trimmingCharacters(in: .whitespaces) : rawID
        i = dateIdx
      default:
        throw ReceivedError.invalid
      }
    }

    return ReceivedHeader(
      from: from, by: by, with: with, id: id,
      date: date, raw: value)
  }

  private static func stripSemicolon(_ token: String) -> String {
    token.hasSuffix(";") ? String(token.dropLast()) : token
  }

  /// Strip parenthesized comments and collapse runs of whitespace.
  private static func stripComments(_ s: String) -> String {
    var out = ""
    var i = s.startIndex
    while i < s.endIndex {
      let ch = s[i]
      if ch == "(" {
        var depth = 1
        i = s.index(after: i)
        while i < s.endIndex, depth > 0 {
          if s[i] == "(" { depth += 1 } else if s[i] == ")" { depth -= 1 }
          i = s.index(after: i)
        }
        out.append(" ")
      } else {
        out.append(ch)
        i = s.index(after: i)
      }
    }
    return out.split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ")
  }
}
