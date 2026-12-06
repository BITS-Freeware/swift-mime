/// A parsed Internet Message Format message (RFC 5322).
///
/// A message is a header block followed by an optional body, separated by a
/// blank line. The header block is split into header fields, each with byte
/// ranges into `raw`. The body is the range of bytes after the blank line.
/// `raw` always holds the exact bytes the message was parsed from, so the
/// original can be rebuilt byte-for-byte.
public struct Message: Sendable, Equatable {
    /// The exact bytes the message was parsed from.
    public var raw: [UInt8]
    /// The header fields, in order.
    public var headers: [HeaderField]
    /// The range of the body bytes in `raw` (empty if there is no body).
    public var bodyRange: Range<Int>
}

/// Errors returned by `Message.parse`.
public enum MIMEError: Error, Equatable, Sendable {
    /// The input is empty; there is no message to read.
    case empty
}

extension Message {
    /// Parse a message from a contiguous byte buffer.
    ///
    /// The header block is the lines before the first blank line. Line ends
    /// may be CRLF or bare LF. Header fields are unfolded and given byte
    /// ranges into `raw`.
    public static func parse(_ bytes: [UInt8]) throws -> Message {
        guard !bytes.isEmpty else { throw MIMEError.empty }
        let allLines = lines(bytes)
        // The header block is the lines before the first blank line.
        var headerCount = allLines.count
        var blankIndex: Int? = nil
        for (i, line) in allLines.enumerated() {
            if line.content.isEmpty {
                headerCount = i
                blankIndex = i
                break
            }
        }
        let bodyStart: Int
        if let blank = blankIndex {
            bodyStart = allLines[blank].terminator.upperBound
        } else {
            bodyStart = bytes.count
        }
        let bodyRange = bodyStart..<bytes.count
        let headerLines = Array(allLines[0..<headerCount])
        let headers = Self.parseHeaderFields(headerLines, bytes: bytes)
        return Message(raw: bytes, headers: headers, bodyRange: bodyRange)
    }

    private static func parseHeaderFields(_ headerLines: [Line], bytes: [UInt8]) -> [HeaderField] {
        var fields: [HeaderField] = []
        var i = 0
        while i < headerLines.count {
            let first = headerLines[i]
            guard let colon = Self.findColon(first, bytes: bytes) else {
                // A header line without a colon is not a field; skip it.
                i += 1
                continue
            }
            let nameStart = first.content.lowerBound
            let nameEnd = colon
            let valueStart = colon + 1
            var last = i
            var j = i + 1
            while j < headerLines.count && Self.startsWithWSP(headerLines[j], bytes: bytes) {
                last = j
                j += 1
            }
            let valueEnd = headerLines[last].content.upperBound
            let nameRange = nameStart..<nameEnd
            let valueRange = valueStart..<valueEnd
            let fieldRange = nameStart..<valueEnd
            let name = Self.trim(String(decoding: bytes[nameRange], as: UTF8.self))
            let value = Self.unfold(headerLines[i...last], valueStart: valueStart, bytes: bytes)
            fields.append(HeaderField(
                name: name,
                value: value,
                nameRange: nameRange,
                valueRange: valueRange,
                fieldRange: fieldRange
            ))
            i = j
        }
        return fields
    }

    private static func findColon(_ line: Line, bytes: [UInt8]) -> Int? {
        for i in line.content {
            if bytes[i] == 0x3A { return i }
        }
        return nil
    }

    private static func startsWithWSP(_ line: Line, bytes: [UInt8]) -> Bool {
        let start = line.content.lowerBound
        guard start < line.content.upperBound else { return false }
        let b = bytes[start]
        return b == 0x20 || b == 0x09
    }

    private static func unfold(_ lineSlice: ArraySlice<Line>, valueStart: Int, bytes: [UInt8]) -> String {
        var parts: [String] = []
        for (idx, line) in lineSlice.enumerated() {
            let partStart: Int
            if idx == 0 {
                partStart = valueStart
            } else {
                var s = line.content.lowerBound
                while s < line.content.upperBound && (bytes[s] == 0x20 || bytes[s] == 0x09) {
                    s += 1
                }
                partStart = s
            }
            let partEnd = line.content.upperBound
            if partStart < partEnd {
                parts.append(String(decoding: bytes[partStart..<partEnd], as: UTF8.self))
            }
        }
        return Self.trim(parts.joined(separator: " "))
    }

    private static func trim(_ s: String) -> String {
        var start = s.startIndex
        var end = s.endIndex
        while start < end {
            let c = s[start]
            if c == " " || c == "\t" { start = s.index(after: start) } else { break }
        }
        while end != start {
            let prev = s.index(before: end)
            let c = s[prev]
            if c == " " || c == "\t" { end = prev } else { break }
        }
        return String(s[start..<end])
    }
}
