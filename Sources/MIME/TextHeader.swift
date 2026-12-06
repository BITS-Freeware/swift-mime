import Foundation

/// A plain text header value (RFC 5322 section 3.6.5 subject, 3.6.6 comments
/// and 3.6.7 keywords are `phrase`/`text` values; the encoded-word decoding
/// is handled by M3).
public struct TextHeader: Sendable, Equatable {
  public let value: String

  public init(_ value: String) {
    self.value = value
  }
}

public enum TextHeaderError: Error, Equatable, Sendable {
  case invalid
}

public enum TextHeaderParser {
  public static func parse(_ value: String) throws -> TextHeader {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { throw TextHeaderError.invalid }
    // A single header value must not contain CR or LF.
    guard !trimmed.contains("\r") && !trimmed.contains("\n") else {
      throw TextHeaderError.invalid
    }
    let decoded = (try? EncodedWord.decode(trimmed)) ?? trimmed
    return TextHeader(decoded)
  }
}
