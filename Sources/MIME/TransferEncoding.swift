import Foundation

/// Transfer-encoding decoders (RFC 2045 §6).
public enum TransferEncodingError: Error, Equatable, Sendable {
  case invalid
}

public enum TransferEncoding {
  /// Decode the given `Content-Transfer-Encoding` value's body bytes.
  public static func decode(_ encoding: String, _ bytes: [UInt8]) throws -> [UInt8] {
    switch encoding.lowercased() {
    case "7bit", "8bit", "binary": return bytes
    case "base64": return try decodeBase64(bytes)
    case "quoted-printable": return decodeQuotedPrintable(bytes)
    case "x-uuencode": return try decodeUUEncoded(bytes)
    default: throw TransferEncodingError.invalid
    }
  }

  /// Encode bytes with the given transfer encoding.
  public static func encode(_ encoding: String, _ bytes: [UInt8]) throws -> [UInt8] {
    switch encoding.lowercased() {
    case "7bit", "8bit", "binary": return bytes
    case "base64": return [UInt8](Data(bytes).base64EncodedData())
    case "quoted-printable": return encodeQuotedPrintable(bytes)
    default: throw TransferEncodingError.invalid
    }
  }

  static func decodeBase64(_ bytes: [UInt8]) throws -> [UInt8] {
    let filtered = bytes.filter { $0 != 0x0D && $0 != 0x0A && $0 != 0x20 && $0 != 0x09 }
    let s = String(decoding: filtered, as: UTF8.self)
    guard let d = Data(base64Encoded: s) else { throw TransferEncodingError.invalid }
    return [UInt8](d)
  }

  static func decodeQuotedPrintable(_ bytes: [UInt8]) -> [UInt8] {
    var out: [UInt8] = []
    var i = 0
    while i < bytes.count {
      let b = bytes[i]
      if b == 0x3D && i + 2 < bytes.count {
        let hi = hexVal(bytes[i + 1])
        let lo = hexVal(bytes[i + 2])
        if let h = hi, let l = lo {
          out.append(UInt8(h * 16 + l))
          i += 3
          continue
        }
      }
      if b == 0x0D, i + 1 < bytes.count, bytes[i + 1] == 0x0A {
        i += 2
        continue
      }
      if b == 0x0A {
        i += 1
        continue
      }
      if b == 0x0D {
        i += 1
        continue
      }
      out.append(b)
      i += 1
    }
    return out
  }

  static func encodeQuotedPrintable(_ bytes: [UInt8]) -> [UInt8] {
    var out: [UInt8] = []
    for b in bytes {
      switch b {
      case 0x0D:
        continue  // bare CR skipped; CRLF handled on LF
      case 0x0A:
        out.append(0x0D); out.append(0x0A)
      case 0x3D:
        out.append(0x3D); out.append(0x33); out.append(0x44)
      case 0x21...0x7A, 0x7C...0x7E:
        out.append(b)
      case 0x09, 0x20:
        out.append(b)
      default:
        let hi = Int(b >> 4), lo = Int(b & 0x0F)
        out.append(0x3D)
        out.append(hexDigit(hi))
        out.append(hexDigit(lo))
      }
    }
    return out
  }

  static func decodeUUEncoded(_ bytes: [UInt8]) throws -> [UInt8] {
    var out: [UInt8] = []
    let msg = String(decoding: bytes, as: UTF8.self)
    let lines = msg.split(separator: "\n", omittingEmptySubsequences: false)
    for line in lines {
      let arr = Array(line)
      guard let lenChar = arr.first else { continue }
      let len = Int(lenChar.asciiValue ?? 0) - 32
      let lenField = len
      if lenField <= 0 { continue }
      let dataChars = arr.dropFirst().prefix(45).compactMap { (c: Character) -> UInt8? in
        guard let a = c.asciiValue else { return nil }
        return a &- 32
      }
      var block: [UInt8] = []
      var i = 0
      while i + 4 <= dataChars.count {
        let a = Int(dataChars[i]), b = Int(dataChars[i + 1]), c = Int(dataChars[i + 2]), d = Int(dataChars[i + 3])
        block.append(UInt8((a << 2) | (b >> 4)))
        block.append(UInt8(((b & 0x0F) << 4) | (c >> 2)))
        block.append(UInt8(((c & 0x03) << 6) | d))
        i += 4
      }
      out.append(contentsOf: block.prefix(lenField))
    }
    return out
  }

  static func hexDigit(_ n: Int) -> UInt8 {
    n < 10 ? UInt8(48 + n) : UInt8(65 + n - 10)
  }

  static func hexVal(_ b: UInt8) -> Int? {
    switch b {
    case UInt8(48)...UInt8(57): return Int(b - UInt8(48))
    case UInt8(97)...UInt8(102): return Int(b - UInt8(97)) + 10
    case UInt8(65)...UInt8(70): return Int(b - UInt8(65)) + 10
    default: return nil
    }
  }
}

extension Character {
  fileprivate var asciiValue: UInt8? {
    if self.unicodeScalars.count == 1, let s = self.unicodeScalars.first, s.value < 128 {
      return UInt8(s.value)
    }
    return nil
  }
}
