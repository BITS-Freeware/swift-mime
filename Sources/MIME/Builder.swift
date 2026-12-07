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

public struct MessageBuilderPart {
  public var mimeType: String
  public var parameters: [String: String]
  public var contentTransferEncoding: String?
  public var body: [UInt8]
  public var headers: [(name: String, value: String)]
  public init(mimeType: String, parameters: [String: String] = [:], contentTransferEncoding: String? = nil, body: [UInt8], headers: [(name: String, value: String)] = []) {
    self.mimeType = mimeType
    self.parameters = parameters
    self.contentTransferEncoding = contentTransferEncoding
    self.body = body
    self.headers = headers
  }
}

extension MessageBuilder {
  /// Build a multipart message with the given top-level parts.
  public func buildMultipart(subtype: String = "mixed", parts: [MessageBuilderPart]) -> [UInt8] {
    let boundary = "----=_mime_boundary_\(random.randomToken(12))"
    var raw = ""
    if !from.isEmpty { raw += MessageBuilder.foldHeader("From", from) + "\r\n" }
    if !to.isEmpty { raw += MessageBuilder.foldHeader("To", to) + "\r\n" }
    if !subject.isEmpty { raw += MessageBuilder.foldHeader("Subject", subject) + "\r\n" }
    let d = date ?? clock.now()
    raw += "Date: \(MessageBuilder.formatDate(d))\r\n"
    raw += MessageBuilder.foldHeader("Message-ID", "<\(messageId ?? random.randomToken(12))@example.com>") + "\r\n"
    raw += "MIME-Version: 1.0\r\n"
    raw += "Content-Type: multipart/\(subtype); boundary=\"\(boundary)\"\r\n"
    raw += "\r\n"
    for part in parts {
      raw += "--\(boundary)\r\n"
      let ptype = part.mimeType
      var pt = ptype
      var paramStrings = part.parameters.sorted(by: { $0.key < $1.key }).map { key, value in "\(key)=\"\(value)\"" }
      if !paramStrings.isEmpty { pt += "; " + paramStrings.joined(separator: "; ") }
      raw += "Content-Type: \(pt)\r\n"
      if let cte = part.contentTransferEncoding { raw += "Content-Transfer-Encoding: \(cte)\r\n" }
      for h in part.headers { raw += MessageBuilder.foldHeader(h.name, h.value) + "\r\n" }
      raw += "\r\n"
      raw += String(decoding: part.body, as: UTF8.self)
      if !raw.hasSuffix("\r\n") && !part.body.isEmpty { raw += "\r\n" }
    }
    raw += "--\(boundary)--\r\n"
    return Array(raw.utf8)
  }
}
