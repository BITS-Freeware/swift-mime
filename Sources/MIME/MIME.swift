/// A parsed Internet Message Format message (RFC 5322).
///
/// This is the M0 skeleton. The real structure — header fields with byte
/// ranges, the body, and the MIME part tree — lands in M1 and M4. For now a
/// message keeps the raw bytes it was parsed from so the original can always
/// be rebuilt exactly.
public struct Message: Sendable, Equatable {
    /// The exact bytes the message was parsed from.
    public var raw: [UInt8]

    public init(raw: [UInt8]) {
        self.raw = raw
    }
}

/// Errors returned by `Message.parse`.
public enum MIMEError: Error, Equatable, Sendable {
    /// The input is empty; there is no message to read.
    case empty
}

extension Message {
    /// Parse a message from a contiguous byte buffer.
    ///
    /// M0: accepts any non-empty buffer and keeps the bytes. The real
    /// header/body split and MIME part tree arrive in M1 and M4.
    public static func parse(_ bytes: [UInt8]) throws -> Message {
        guard !bytes.isEmpty else { throw MIMEError.empty }
        return Message(raw: bytes)
    }
}
