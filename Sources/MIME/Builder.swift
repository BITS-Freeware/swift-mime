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
    if !from.isEmpty { raw += "From: \(from)\r\n" }
    if !to.isEmpty { raw += "To: \(to)\r\n" }
    if !subject.isEmpty { raw += "Subject: \(subject)\r\n" }
    let d = date ?? clock.now()
    raw += "Date: \(MessageBuilder.formatDate(d))\r\n"
    raw += "Message-ID: <\(messageId ?? random.randomToken(12))@example.com>\r\n"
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
