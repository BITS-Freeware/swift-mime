import Foundation

/// A parsed MIME body part (RFC 2045-2046).
public struct MIMEPart: Sendable, Equatable {
  /// The part's MIME type, e.g. `"text/plain"`.
  public var mimeType: String
  /// Lowercased parameter name → decoded value.
  public var parameters: [String: String]
  /// The raw `Content-Transfer-Encoding` header, if present.
  public var contentTransferEncoding: String?
  /// The part's headers (those other than Content-Type / Content-Transfer-Encoding).
  public var headers: [HeaderField]
  /// The body bytes of this part.
  public var body: [UInt8]
  /// Subparts, present only for multipart content types.
  public var subparts: [MIMEPart]?
  /// The preamble: bytes before the first boundary delimiter.
  public var preamble: [UInt8]?
  /// The epilogue: bytes after the closing boundary delimiter.
  public var epilogue: [UInt8]?
  /// The absolute range of this part's bytes in the message's raw buffer
  /// (for the top-level part this covers the whole body). Nil if the part
  /// was constructed by hand (not parsed).
  public var range: Range<Int>?

  public init(
    mimeType: String, parameters: [String: String], contentTransferEncoding: String?,
    headers: [HeaderField], body: [UInt8], subparts: [MIMEPart]?,
    preamble: [UInt8]? = nil, epilogue: [UInt8]? = nil,
    range: Range<Int>? = nil
  ) {
    self.range = range
    self.mimeType = mimeType
    self.parameters = parameters
    self.contentTransferEncoding = contentTransferEncoding
    self.headers = headers
    self.body = body
    self.subparts = subparts
    self.preamble = preamble
    self.epilogue = epilogue
  }

  /// Rebuild this part's exact bytes from the parent message's raw buffer.
  /// Returns nil if the part has no byte range (e.g. built by hand).
  public func rebuild(from raw: [UInt8]) -> [UInt8]? {
    guard let range = range, range.upperBound <= raw.count else { return nil }
    return Array(raw[range])
  }

  /// The optional `filename` / `name` parameter from Content-Type, or the
  /// `filename` (or `name`) from the `Content-Disposition` header.
  public var filename: String? {
    if let n = parameters["filename"] ?? parameters["name"] { return n }
    guard let disp = headers.first(where: { $0.name.lowercased() == "content-disposition" }) else { return nil }
    // Split on ';' at top level and look for filename/name parameters.
    let parts = disp.value.components(separatedBy: ";")
    for p in parts.dropFirst() {
      let trimmed = p.trimmingCharacters(in: .whitespaces)
      if let eq = trimmed.firstIndex(of: "=") {
        let key = trimmed[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
        let val = trimmed[trimmed.index(after: eq)...].trimmingCharacters(in: .whitespaces)
        if key == "filename" || key == "name" {
          return val.replacingOccurrences(of: "\"", with: "")
        }
      }
    }
    return nil
  }

  /// The part's body with `Content-Transfer-Encoding` applied (RFC 2045).
  public func decodedBody() throws -> [UInt8] {
    if let enc = contentTransferEncoding {
      return try TransferEncoding.decode(enc, body)
    }
    return body
  }

  /// For `message/rfc822` parts, parse the decoded body as a nested message.
  /// Returns nil for non-`message/rfc822` parts.
  public func nestedMessage() throws -> Message? {
    guard mimeType == "message/rfc822" else { return nil }
    let decoded = try decodedBody()
    return try Message.parse(decoded)
  }

  /// Recursively decode subparts, attaching each part's decoded body.
  public func fullyDecoded() throws -> MIMEPart {
    let decodedBody = try decodedBody()
    guard let parts = subparts else {
      return MIMEPart(mimeType: mimeType, parameters: parameters,
                      contentTransferEncoding: contentTransferEncoding,
                      headers: headers, body: decodedBody, subparts: nil,
                      preamble: preamble, epilogue: epilogue)
    }
    var newParts: [MIMEPart] = []
    for p in parts {
      newParts.append(try p.fullyDecoded())
    }
    return MIMEPart(mimeType: mimeType, parameters: parameters,
                    contentTransferEncoding: contentTransferEncoding,
                    headers: headers, body: decodedBody, subparts: newParts,
                    preamble: preamble, epilogue: epilogue)
  }
}

public enum MIMETypeError: Error, Equatable, Sendable {
  case invalid
}

public struct MIMEType: Sendable, Equatable {
  public var type: String
  public var parameters: [String: String]
}

public enum MIMETypeParser {
  /// Parse a `Content-Type` value (`type/subtype; param=value; ...`).
  /// Lenient: unknown parameters are preserved; quoted strings are decoded.
  /// RFC 2231 continuations (`name*=index*charset'lang'value`) are
  /// reassembled into the plain parameter name.
  public static func parse(_ value: String) throws -> MIMEType {
    let trimmed = trimWSP(value)
    guard !trimmed.isEmpty else { throw MIMETypeError.invalid }
    let bytes = Array(trimmed.utf8)
    var i = 0
    while i < bytes.count && !isParamSep(bytes[i]) { i += 1 }
    let type = String(decoding: bytes[0..<i], as: UTF8.self).lowercased()
    guard type.contains("/") else { throw MIMETypeError.invalid }
    var entries: [(name: String, value: String)] = []
    var j = i
    while j < bytes.count {
      while j < bytes.count && isParamSep(bytes[j]) { j += 1 }
      if j >= bytes.count { break }
      let nameStart = j
      while j < bytes.count && !isParamSep(bytes[j]) && bytes[j] != 0x3D { j += 1 }
      let name = String(decoding: bytes[nameStart..<j], as: UTF8.self).lowercased()
      guard !name.isEmpty else { throw MIMETypeError.invalid }
      while j < bytes.count && isParamSep(bytes[j]) { j += 1 }
      guard j < bytes.count, bytes[j] == 0x3D else { throw MIMETypeError.invalid }
      j += 1
      while j < bytes.count && isParamSep(bytes[j]) { j += 1 }
      var decoded = ""
      if j < bytes.count && bytes[j] == 0x22 {
        j += 1
        while j < bytes.count && bytes[j] != 0x22 {
          if bytes[j] == 0x5C && j + 1 < bytes.count {
            j += 1
            decoded.append(Character(Unicode.Scalar(bytes[j])))
            j += 1
            continue
          }
          decoded.append(Character(Unicode.Scalar(bytes[j])))
          j += 1
        }
        j += 1
      } else {
        let valueStart = j
        while j < bytes.count && !isParamSep(bytes[j]) { j += 1 }
        decoded = String(decoding: bytes[valueStart..<j], as: UTF8.self)
      }
      entries.append((name, decoded))
    }
    let parameters = reassembleContinuations(entries)
    return MIMEType(type: type, parameters: parameters)
  }

  /// Reassemble RFC 2231 continuation parameters.
  /// Entries with names ending in `*` are grouped by base name, sorted by
  /// index, and concatenated after percent-decoding.
  static func reassembleContinuations(_ entries: [(name: String, value: String)]) -> [String:
    String]
  {
    var out: [String: String] = [:]
    var continuation: [String: [(index: Int, value: String, charset: String)]] = [:]
    for e in entries {
      if e.name.hasSuffix("*") {
        let base = String(e.name.dropLast())
        let star = e.value.firstIndex(of: "*")
        var index = 0
        var rest = e.value
        var charset = "us-ascii"
        if let star {
          let idxStr = String(e.value[..<star])
          if let idx = Int(idxStr) { index = idx }
          rest = String(e.value[e.value.index(after: star)...])
        }
        if let q1 = rest.firstIndex(of: "'") {
          charset = String(rest[..<q1]).lowercased()
          rest = String(rest[rest.index(after: q1)...])
          if let q2 = rest.firstIndex(of: "'") {
            rest = String(rest[rest.index(after: q2)...])
          }
        }
        continuation[base, default: []].append((index, rest, charset))
        continue
      }
      out[e.name] = e.value
    }
    for (base, parts) in continuation {
      let sorted = parts.sorted { $0.index < $1.index }
      var decoded = ""
      for part in sorted {
        let bytes = percentDecodeBytes(part.value)
        decoded += MIMECharsetTables.decode(part.charset, bytes)
          ?? String(decoding: bytes, as: UTF8.self)
      }
      out[base] = decoded
    }
    return out
  }

  static func percentDecode(_ s: String) -> String {
    String(decoding: percentDecodeBytes(s), as: UTF8.self)
  }

  static func percentDecodeBytes(_ s: String) -> [UInt8] {
    let bytes = Array(s.utf8)
    var out: [UInt8] = []
    var i = 0
    while i < bytes.count {
      if bytes[i] == 0x25 && i + 2 < bytes.count {
        let hi = hexVal(bytes[i + 1])
        let lo = hexVal(bytes[i + 2])
        if let h = hi, let l = lo {
          out.append(UInt8(h * 16 + l))
          i += 3
          continue
        }
      }
      out.append(bytes[i])
      i += 1
    }
    return out
  }

  static func hexVal(_ b: UInt8) -> Int? {
    switch b {
    case UInt8(48)...UInt8(57): return Int(b - UInt8(48))
    case UInt8(97)...UInt8(102): return Int(b - UInt8(97)) + 10
    case UInt8(65)...UInt8(70): return Int(b - UInt8(65)) + 10
    default: return nil
    }
  }

  static func isParamSep(_ b: UInt8) -> Bool {
    b == 0x3B || b == 0x20 || b == 0x09
  }

  static func trimWSP(_ s: String) -> String {
    var out = s
    while let f = out.first, f == " " || f == "\t" { out.removeFirst() }
    while let l = out.last, l == " " || l == "\t" { out.removeLast() }
    return out
  }
}

public enum BodyParser {
  /// Parse a message's body as a single MIME part.
  public static func parse(_ message: Message, limits: MIMELimits = MIMELimits()) throws -> MIMEPart {
    let bodyRange = message.bodyRange
    let body = Array(message.raw[bodyRange])
    return try parse(body, headers: message.headers, limits: limits,
                     depth: 0, partCount: 0, base: bodyRange.lowerBound)
  }

  public static func parse(_ body: [UInt8], headers: [HeaderField],
                           limits: MIMELimits = MIMELimits(),
                           depth: Int = 0,
                           partCount: Int = 0,
                           base: Int = 0) throws -> MIMEPart {
    if depth > limits.maxDepth { throw LimitsError.maxDepthExceeded }
    if partCount + 1 > limits.maxParts { throw LimitsError.tooManyParts }
    if body.count > limits.maxPartBodyLength { throw LimitsError.partBodyTooLarge }
    var contentType: String?
    var contentTransferEncoding: String?
    var partHeaders: [HeaderField] = []
    for h in headers {
      let key = h.name.lowercased()
      if key == "content-type" {
        contentType = h.value
      } else if key == "content-transfer-encoding" {
        contentTransferEncoding = h.value
      } else if key == "content-disposition" || key == "content-id"
        || key == "content-description" || key == "content-location"
        || key == "content-language"
      {
        partHeaders.append(h)
      }
    }
    let parsed = try MIMETypeParser.parse(contentType ?? "text/plain")
    if parsed.type.hasPrefix("multipart/") {
      guard let boundary = parsed.parameters["boundary"] else {
        throw MIMETypeError.invalid
      }
      let split = splitMultipart(body, boundary: boundary)
      var next = partCount + 1
      var parts: [MIMEPart] = []
      for seg in split.segments {
        let p = try parse(seg.body, headers: seg.headers, limits: limits,
                          depth: depth + 1, partCount: next,
                          base: base + seg.range.lowerBound)
        parts.append(p)
        next += 1 + countParts(p) - 1
      }
      return MIMEPart(
        mimeType: parsed.type, parameters: parsed.parameters,
        contentTransferEncoding: contentTransferEncoding,
        headers: partHeaders, body: body, subparts: parts,
        preamble: split.preamble, epilogue: split.epilogue,
        range: base..<(base + body.count))
    }
    return MIMEPart(
      mimeType: parsed.type, parameters: parsed.parameters,
      contentTransferEncoding: contentTransferEncoding,
      headers: partHeaders, body: body, subparts: nil,
      range: base..<(base + body.count))
  }

  static func countParts(_ part: MIMEPart) -> Int {
    var n = 1
    if let subs = part.subparts {
      for s in subs { n += countParts(s) }
    }
    return n
  }

  /// Split a multipart body into (body, headers) for each part.
  static func splitMultipart(_ bytes: [UInt8], boundary: String) -> (
    preamble: [UInt8]?, epilogue: [UInt8]?,
    segments: [(body: [UInt8], headers: [HeaderField], range: Range<Int>)]
  ) {
    let delim = Array("--\(boundary)".utf8)
    var preamble: [UInt8]? = nil
    var epilogue: [UInt8]? = nil
    var segments: [(body: [UInt8], headers: [HeaderField], range: Range<Int>)] = []
    var i = 0
    while i < bytes.count {
      if i + delim.count <= bytes.count && Array(bytes[i..<(i + delim.count)]) == delim {
        let after = i + delim.count
        if preamble == nil {
          // first boundary: preamble is bytes before it
          preamble = Array(bytes[0..<i])
        }
        if after + 1 < bytes.count && bytes[after] == 0x2D && bytes[after + 1] == 0x2D {
          // Close delimiter: epilogue after the line containing it.
          var j = after + 2
          while j < bytes.count && bytes[j] != 0x0A { j += 1 }
          if j < bytes.count { j += 1 }
          if j < bytes.count { epilogue = Array(bytes[j..<bytes.count]) }
          return (preamble, epilogue, segments)
        }
        var j = after
        while j < bytes.count && bytes[j] != 0x0A { j += 1 }
        if j < bytes.count && bytes[j] == 0x0A { j += 1 }
        let segmentStart = j
        var segEnd = bytes.count
        var k = j
        while k < bytes.count {
          if k + delim.count <= bytes.count
            && Array(bytes[k..<(k + delim.count)]) == delim
          {
            segEnd = k
            break
          }
          k += 1
        }
        let raw = trimTrailingCRLF(Array(bytes[segmentStart..<segEnd]))
        let parts = splitHeaderBody(raw)
        // The segment's trimmed body starts at segmentStart in the multipart body.
        segments.append((parts.body, parts.headers, segmentStart..<(segmentStart + raw.count)))
        i = segEnd
      } else {
        i += 1
      }
    }
    if preamble == nil { preamble = [] }  // no opening delimiter: whole body is preamble
    return (preamble, epilogue, segments)
  }

  static func trimTrailingCRLF(_ bytes: [UInt8]) -> [UInt8] {
    var b = bytes
    while !b.isEmpty && (b[b.count - 1] == 0x0A || b[b.count - 1] == 0x0D) { b.removeLast() }
    return b
  }

  static func splitHeaderBody(_ bytes: [UInt8]) -> (headers: [HeaderField], body: [UInt8]) {
    let allLines = lines(bytes)
    var headerCount = allLines.count
    var blankIndex: Int? = nil
    for (i, line) in allLines.enumerated() {
      if line.content.isEmpty {
        headerCount = i
        blankIndex = i
        break
      }
    }
    let headerSlice = Array(allLines[0..<headerCount])
    let headerFields = Message.parseHeaderFields(headerSlice, bytes: bytes)
    let bodyStart: Int
    if let blank = blankIndex {
      bodyStart = allLines[blank].terminator.upperBound
    } else {
      bodyStart = bytes.count
    }
    return (headerFields, Array(bytes[bodyStart..<bytes.count]))
  }
}
