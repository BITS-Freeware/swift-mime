/// A single line of a message, split on CRLF or bare LF.
///
/// `content` is the range of the line's bytes excluding its terminator.
/// `terminator` is the range of the line-ending bytes (CRLF or LF); it is
/// empty for a final line that has no terminator.
struct Line: Equatable {
    let content: Range<Int>
    let terminator: Range<Int>
}

/// Split a byte buffer into lines, accepting CRLF and bare LF line ends.
///
/// This is the only place line endings are interpreted, so the rest of the
/// parser works on logical lines. A trailing line without a terminator is
/// still returned.
func lines(_ bytes: [UInt8]) -> [Line] {
    var result: [Line] = []
    var start = 0
    let count = bytes.count
    while start < count {
        var i = start
        var found = false
        while i < count {
            if bytes[i] == 0x0A { // LF
                found = true
                break
            }
            i += 1
        }
        if !found {
            result.append(Line(content: start..<count, terminator: count..<count))
            break
        }
        let lf = i
        var contentEnd = lf
        var termStart = lf
        if lf > 0 && bytes[lf - 1] == 0x0D { // CR
            contentEnd = lf - 1
            termStart = lf - 1
        }
        result.append(Line(content: start..<contentEnd, terminator: termStart..<(lf + 1)))
        start = lf + 1
    }
    return result
}
