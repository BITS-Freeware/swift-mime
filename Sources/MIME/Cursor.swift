/// A small cursor over a string used by the structured header parsers.
///
/// Parsers are recursive descent over the characters of an unfolded header
/// value. The cursor tracks the current position and offers the primitives
/// (peek, match, skip) the parsers build on.
struct Cursor {
    let chars: [Character]
    var pos: Int

    init(_ s: String) {
        self.chars = Array(s)
        self.pos = 0
    }

    /// The character at the current position, or nil at end of input.
    var current: Character? {
        pos < chars.count ? chars[pos] : nil
    }

    /// True when the cursor has reached the end of the input.
    var done: Bool { pos >= chars.count }

    /// Advance the cursor by one character.
    mutating func advance() {
        if pos < chars.count { pos += 1 }
    }

    /// The character `n` ahead (0 = current), or nil if past the end.
    func peek(_ n: Int = 1) -> Character? {
        let i = pos + n
        return i < chars.count ? chars[i] : nil
    }

    /// Consume the current character if it equals `c`; return whether it did.
    mutating func match(_ c: Character) -> Bool {
        if let cur = current, cur == c {
            pos += 1
            return true
        }
        return false
    }

    /// Skip over any run of whitespace (space or tab).
    mutating func skipWSP() {
        while let c = current, c == " " || c == "\t" {
            pos += 1
        }
    }
}

/// Trim leading and trailing spaces and tabs from a string.
///
/// A Foundation-free replacement for `trimmingCharacters(in: .whitespaces)`,
/// which is not available on Linux.
func trimWSP(_ s: String) -> String {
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
