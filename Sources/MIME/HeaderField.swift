/// A single header field of a message (RFC 5322 section 3.1).
///
/// The field is stored with byte ranges into the message's raw buffer so the
/// exact original bytes can always be recovered. `value` is the unfolded
/// field value, trimmed of leading and trailing whitespace; the raw, folded
/// bytes are available through `valueRange`.
public struct HeaderField: Sendable, Equatable {
    /// The field name (e.g. `Subject`), without the colon.
    public let name: String
    /// The unfolded field value, trimmed of leading and trailing whitespace.
    public let value: String
    /// The range of the field name in the message's raw bytes.
    public let nameRange: Range<Int>
    /// The range of the raw (possibly folded) field value in the raw bytes.
    public let valueRange: Range<Int>
    /// The range of the whole field (name, colon, and value) in the raw bytes.
    public let fieldRange: Range<Int>
}
