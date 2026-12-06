import Foundation

/// Decoded RFC 2047 encoded words.
///
/// An encoded word is `=?charset?encoding?text?=` where `encoding` is `B`
/// (base64) or `Q` (quoted-printable-ish). Adjacent encoded words are decoded
/// and concatenated; for the purpose of display, linear-space whitespace
/// between encoded words is ignored.
public enum EncodedWordError: Error, Equatable, Sendable {
  case invalid
}

public enum EncodedWord {
  /// Decode all encoded words in `value`, leaving non-encoded text byte-for-byte.
  ///
  /// Raises `EncodedWordError.invalid` on a malformed encoded word.
  /// A `=?` that is not a well-formed encoded word is left as literal text.
  public static func decode(_ value: String) throws -> String {
    let bytes = Array(value.utf8)
    var out = Data()
    var i = 0
    while i < bytes.count {
      if bytes[i] == UInt8(61) && i + 1 < bytes.count && bytes[i + 1] == UInt8(63),
        let end = findClose(bytes: bytes, from: i + 2)
      {
        let body = String(decoding: bytes[(i + 2)..<end], as: UTF8.self)
        let decoded = try decodeWord(body)
        out.append(contentsOf: Array(decoded.utf8))
        let after = skipLinearWhite(bytes, from: end + 2)
        if after < bytes.count, bytes[after] == UInt8(61), after + 1 < bytes.count,
          bytes[after + 1] == UInt8(63)
        {
          i = after
        } else {
          i = end + 2
        }
      } else {
        out.append(bytes[i])
        i += 1
      }
    }
    return String(decoding: out, as: UTF8.self)
  }

  static func decodeWord(_ body: String) throws -> String {
    let parts = body.split(separator: "?", omittingEmptySubsequences: false).map(String.init)
    guard parts.count == 3 else { throw EncodedWordError.invalid }
    let charset = parts[0].lowercased()
    let encoding = parts[1].uppercased()
    let text = parts[2]

    let decoded: Data
    switch encoding {
    case "B":
      guard let d = Data(base64Encoded: text) else { throw EncodedWordError.invalid }
      decoded = d
    case "Q":
      decoded = Data(try decodeQ(text))
    default:
      throw EncodedWordError.invalid
    }

    guard let text = MIMECharsetTables.decode(charset, Array(decoded)) else {
      throw EncodedWordError.invalid
    }
    return text
  }

  static func findClose(bytes: [UInt8], from start: Int) -> Int? {
    var i = start
    while i + 1 < bytes.count {
      if bytes[i] == UInt8(63) && bytes[i + 1] == UInt8(61) {
        return i
      }
      i += 1
    }
    return nil
  }

  static func skipLinearWhite(_ bytes: [UInt8], from start: Int) -> Int {
    var i = start
    while i < bytes.count,
      bytes[i] == UInt8(32) || bytes[i] == UInt8(9)
        || bytes[i] == UInt8(13) || bytes[i] == UInt8(10)
    {
      i += 1
    }
    return i
  }

  static func decodeQ(_ text: String) throws -> [UInt8] {
    var out: [UInt8] = []
    let bytes = Array(text.utf8)
    var i = 0
    while i < bytes.count {
      if bytes[i] == UInt8(95) {
        out.append(UInt8(32))
        i += 1
      } else if bytes[i] == UInt8(61) && i + 2 < bytes.count {
        let hi = hexVal(bytes[i + 1])
        let lo = hexVal(bytes[i + 2])
        guard let h = hi, let l = lo else { throw EncodedWordError.invalid }
        out.append(UInt8(h * 16 + l))
        i += 3
      } else {
        out.append(bytes[i])
        i += 1
      }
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
}

extension EncodedWord {
  /// Encode a string as an RFC 2047 encoded word using `utf-8`.
  /// Produces `=?utf-8?Q?<qp-encoded>?=` (Q-encoding) when all bytes are printable-ASCII,
  /// otherwise base64 (`B`) encoding.
  public static func encode(_ value: String, charset: String = "utf-8") -> String {
    let bytes = Array(value.utf8)
    var isPrintable = true
    for b in bytes {
      if b != 0x20 && (b < 0x21 || b > 0x7E) { isPrintable = false; break }
    }
    if charset.lowercased() == "utf-8" && isPrintable {
      let qp = qpEncode(bytes)
      return "=?utf-8?Q?\(qp)?="
    }
    let b64 = Data(bytes).base64EncodedString()
    return "=?\(charset)?B?\(b64)?="
  }

  static func qpEncode(_ bytes: [UInt8]) -> String {
    var out = ""
    for b in bytes {
      if b == 0x20 { out.append("_") }
      else if (b >= UInt8(0x21) && b <= UInt8(0x7E)) && b != 0x3D && b != 0x3F && b != UInt8(37) {
        out.append(Character(Unicode.Scalar(b)))
      } else {
        out += String(format: "=%02X", b)
      }
    }
    return out
  }
}
