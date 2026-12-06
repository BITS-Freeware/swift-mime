import Foundation

public protocol Clock: Sendable {
  func now() -> Date
}

public struct SystemClock: Clock {
  public init() {}
  public func now() -> Date { Date() }
}

public protocol RandomSource: Sendable {
  func randomToken(_ length: Int) -> String
}

public struct SystemRandom: RandomSource {
  public init() {}
  public func randomToken(_ length: Int) -> String {
    let chars = Array("abcdefghijklmnopqrstuvwxyz0123456789")
    var out = ""
    for _ in 0..<length {
      out.append(chars[Int.random(in: 0..<chars.count)])
    }
    return out
  }
}

public struct MessageBuilder {
  public var from: String = ""
  public var to: String = ""
  public var subject: String = ""
  public var messageId: String? = nil
  public var date: Date? = nil
  public var clock: Clock = SystemClock()
  public var random: RandomSource = SystemRandom()
  public var textBody: String = ""

  public init() {}

  public init(
    from: String = "",
    to: String = "",
    subject: String = "",
    messageId: String? = nil,
    date: Date? = nil,
    clock: Clock = SystemClock(),
    random: RandomSource = SystemRandom(),
    textBody: String = ""
  ) {
    self.from = from
    self.to = to
    self.subject = subject
    self.messageId = messageId
    self.date = date
    self.clock = clock
    self.random = random
    self.textBody = textBody
  }

  public func build() -> [UInt8] {
    var raw = ""
    if !from.isEmpty { raw += MessageBuilder.foldHeader("From", from) + "\r\n" }
    if !to.isEmpty { raw += MessageBuilder.foldHeader("To", to) + "\r\n" }
    if !subject.isEmpty { raw += MessageBuilder.foldHeader("Subject", subject) + "\r\n" }
    let d = date ?? clock.now()
    raw += "Date: \(MessageBuilder.formatDate(d))\r\n"
    raw += MessageBuilder.foldHeader("Message-ID", "<\(messageId ?? random.randomToken(12))@example.com>") + "\r\n"
    raw += "\r\n"
    raw += textBody
    if !raw.hasSuffix("\r\n") && !textBody.isEmpty { raw += "\r\n" }
    return Array(raw.utf8)
  }

  static func formatDate(_ d: Date) -> String {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.timeZone = TimeZone(abbreviation: "GMT")
    fmt.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
    return fmt.string(from: d)
  }
}

extension MessageBuilder {
  /// Fold a header line to at most 78 characters (RFC 5322 section 2.2.3).
  /// The fold is a CRLF followed by a single space.
  static func foldHeader(_ name: String, _ value: String, maxLength: Int = 78) -> String {
    let prefix = "\(name): "
    let full = prefix + value
    if full.utf8.count <= maxLength { return full }
    var out = ""
    var remaining = value
    var first = true
    while !remaining.isEmpty {
      let budget = maxLength - (first ? prefix.utf8.count : 1)
      var take = 0
      var seen = 0
      for scalar in remaining.unicodeScalars {
        let u8 = scalar.utf8.count
        if seen + u8 > budget { break }
        seen += u8
        take += 1
      }
      if take == 0 { take = 1 }
      let prefixStr = first ? prefix : " "
      let piece = String(remaining.unicodeScalars.prefix(take))
      out += prefixStr + piece
      remaining = String(remaining.unicodeScalars.dropFirst(take))
      if !remaining.isEmpty { out += "\r\n" }
      first = false
    }
    return out
  }
}
