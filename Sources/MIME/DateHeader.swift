import Foundation

/// A structured date header value (RFC 5322 section 3.3).
///
/// `date` is the decoded instant; `raw` is the original field value.
public struct DateHeader: Sendable, Equatable {
  public let date: Date
  public let raw: String

  public init(date: Date, raw: String) {
    self.date = date
    self.raw = raw
  }
}

/// Errors thrown while parsing a date header.
public enum DateError: Error, Equatable, Sendable {
  case invalid
}

public enum DateHeaderParser {
  private static let months: [String: Int] = [
    "Jan": 1, "Feb": 2, "Mar": 3, "Apr": 4, "May": 5, "Jun": 6,
    "Jul": 7, "Aug": 8, "Sep": 9, "Oct": 10, "Nov": 11, "Dec": 12,
  ]

  /// Named zones to their UTC offset in seconds.
  private static let namedZones: [String: Int] = [
    "GMT": 0, "UT": 0, "Z": 0,
    "EST": -5 * 3600, "EDT": -4 * 3600,
    "CST": -6 * 3600, "CDT": -5 * 3600,
    "MST": -7 * 3600, "MDT": -6 * 3600,
    "PST": -8 * 3600, "PDT": -7 * 3600,
    "AST": -4 * 3600, "ADT": -3 * 3600,
    "HST": -10 * 3600, "NST": -3 * 3600, "NT": -3 * 3600,
  ]

  /// Parse a date header value into a `Date`.
  public static func parse(_ value: String) throws -> DateHeader {
    var tokens = tokenize(value)
    // Optional day-name, e.g. "Fri," — skip it (RFC 5322 3.3).
    if let first = tokens.first, isDayName(first) {
      tokens.removeFirst()
      if tokens.first == "," { tokens.removeFirst() }
    }
    // Now: day month year time [zone]
    guard tokens.count >= 4 else { throw DateError.invalid }
    guard let day = Int(tokens[0]), (1...31).contains(day) else { throw DateError.invalid }
    guard let month = monthNumber(tokens[1]) else { throw DateError.invalid }
    guard let year0 = Int(tokens[2]) else { throw DateError.invalid }
    // RFC 5322 3.3 obsolete: a two-digit year is interpreted as 19xx.
    let year = year0 < 100 ? 1900 + year0 : year0
    let time = tokens[3]
    guard let (hour, minute, second) = parseTime(time) else { throw DateError.invalid }
    var offset: Int
    if tokens.count >= 5 {
      guard let z = zoneOffset(tokens[4]) else { throw DateError.invalid }
      offset = z
    } else {
      offset = 0
    }
    var comps = DateComponents()
    comps.year = year
    comps.month = month
    comps.day = day
    comps.hour = hour
    comps.minute = minute
    comps.second = second
    comps.timeZone = TimeZone(secondsFromGMT: offset)
    guard let date = Calendar(identifier: .gregorian).date(from: comps) else {
      throw DateError.invalid
    }
    return DateHeader(date: date, raw: value)
  }

  private static func tokenize(_ s: String) -> [String] {
    var out: [String] = []
    var cur = ""
    for ch in s {
      if ch == " " || ch == "," {
        if !cur.isEmpty {
          out.append(cur)
          cur = ""
        }
      } else {
        cur.append(ch)
      }
    }
    if !cur.isEmpty { out.append(cur) }
    return out
  }

  private static func isDayName(_ s: String) -> Bool {
    ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].contains(s)
  }

  private static func monthNumber(_ s: String) -> Int? {
    if let n = Int(s), (1...12).contains(n) { return n }
    return months[s]
  }

  private static func parseTime(_ s: String) -> (Int, Int, Int)? {
    let parts = s.split(separator: ":").map(String.init)
    guard parts.count >= 2, let h = Int(parts[0]), let m = Int(parts[1]) else {
      return nil
    }
    let sec = parts.count >= 3 ? (Int(parts[2]) ?? 0) : 0
    guard (0...23).contains(h), (0...59).contains(m), (0...59).contains(sec) else {
      return nil
    }
    return (h, m, sec)
  }

  private static func zoneOffset(_ s: String) -> Int? {
    if let named = namedZones[s] { return named }
    // Numeric offset: +HHMM / -HHMM / +HH:MM
    let cleaned = s.replacingOccurrences(of: ":", with: "")
    guard let sign = cleaned.first, sign == "+" || sign == "-",
      let rest = Int(cleaned.dropFirst()), rest >= 0
    else {
      return nil
    }
    let hours = rest / 100
    let minutes = rest % 100
    guard (0...23).contains(hours), (0...59).contains(minutes) else { return nil }
    let seconds = (hours * 3600) + (minutes * 60)
    return sign == "-" ? -seconds : seconds
  }
}
