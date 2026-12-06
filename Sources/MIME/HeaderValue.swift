/// A structured interpretation of a header field value.
///
/// `Message.parse` leaves `HeaderField.value` as the raw unfolded string.
/// `HeaderValue.parse` decodes the value for the well-known fields into a
/// structured form; anything unrecognized is `.text`.
public enum HeaderValue: Sendable, Equatable {
  /// An address-list (From, To, Cc, Bcc, Reply-To, Sender, Resent-*).
  case addressList(AddressList)
  /// A date (Date, Sender, Resent-Date, and the Received date).
  case date(DateHeader)
  /// A single message-id (Message-ID, In-Reply-To).
  case messageID(MessageIDHeader)
  /// A list of message-ids (References).
  case references([MessageIDHeader])
  /// A received header (Received).
  case received(ReceivedHeader)
  /// A plain text value (Subject, Comments, Keywords, and anything else).
  case text(String)
  /// A validated plain text header value.
  case textHeader(TextHeader)

  /// Decode a header field value for the given field name.
  ///
  /// Field names are compared case-insensitively. Unrecognized names, or
  /// values that fail to parse, fall back to `.text` so parsing a message
  /// never fails because of a single header.
  public static func parse(name: String, value: String) -> HeaderValue {
    let key = name.lowercased()
    switch key {
    case "from", "to", "cc", "bcc", "reply-to", "sender",
      "resent-from", "resent-to", "resent-cc", "resent-bcc",
      "resent-sender":
      if let list = try? AddressList.parse(value) {
        return .addressList(list)
      }
      return .text(value)
    case "date", "resent-date":
      if let d = try? DateHeaderParser.parse(value) {
        return .date(d)
      }
      return .text(value)
    case "message-id", "in-reply-to":
      if let id = try? MessageIDHeaderParser.parse(value) {
        return .messageID(id)
      }
      return .text(value)
    case "references":
      if let refs = try? MessageIDHeaderParser.parseReferences(value) {
        return .references(refs)
      }
      return .text(value)
    case "received":
      if let r = try? ReceivedHeaderParser.parse(value) {
        return .received(r)
      }
      return .text(value)
    case "subject", "comments", "keywords":
      if let t = try? TextHeaderParser.parse(value) {
        return .textHeader(t)
      }
      return .text(value)
    default:
      return .text(value)
    }
  }
}

extension HeaderField {
  /// The structured value of this field, decoded by field name.
  public var structuredValue: HeaderValue {
    HeaderValue.parse(name: name, value: value)
  }
}
