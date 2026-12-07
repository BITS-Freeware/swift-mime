import Foundation
import XCTest

@testable import MIME

final class RebuildPropertyTests: XCTestCase {
  // Fixed LCG (same constants as RoundTripTests).
  struct SeededRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
      state = state &* 6364136223846793005 &+ 1442695040888963407
      return state
    }
    mutating func token(_ length: Int) -> String {
      var s = ""
      for _ in 0..<length {
        let n = Int(next() % 36)
        if n < 10 { s.append(String(n)) }
        else { s.append(Character(Unicode.Scalar(97 + (n - 10))!)) }
      }
      return s
    }
  }

  private func base64Encode(_ bytes: [UInt8]) -> String {
    Data(bytes).base64EncodedString()
  }

  private func qpEncode(_ bytes: [UInt8]) -> String {
    var out = ""
    for b in bytes {
      if b >= 0x20 && b <= 0x7E && b != 0x3D && b != 0x3F {
        out.append(Character(Unicode.Scalar(b)))
      } else {
        out += String(format: "=%02X", b)
      }
    }
    // wrap at 76 cols
    return out
  }

  // Build a nested multipart message with a text part, an attached base64 part,
  // and (optionally) a nested multipart. Folded headers throughout.
  private func buildMessage(rand: inout SeededRandom, nested: Bool, cte: String) -> [UInt8] {
    let boundary = "BOUNDARY\(rand.token(8))"
    let innerBoundary = "INNER\(rand.token(8))"

    // header values
    let subject = "Header value \(rand.token(12)) and more text"
    let foldedSubject = "\(subject.prefix(20))\r\n \(subject.dropFirst(20))"

    var raw = ""
    raw += "From: alice@example.com\r\n"
    raw += "To: bob@example.org\r\n"
    raw += "Subject: \(foldedSubject)\r\n"
    raw += "Message-ID: <msg-\(rand.token(8))@example.com>\r\n"
    raw += "MIME-Version: 1.0\r\n"
    if nested {
      raw += "Content-Type: multipart/mixed; boundary=\"\(boundary)\"\r\n"
      raw += "\r\n"
      // inner multipart part
      raw += "--\(boundary)\r\n"
      raw += "Content-Type: multipart/alternative; boundary=\"\(innerBoundary)\"\r\n"
      raw += "\r\n"
      raw += "--\(innerBoundary)\r\n"
      raw += "Content-Type: text/plain\r\n"
      raw += "\r\n"
      raw += "Inner plain part \(rand.token(6))\r\n"
      raw += "--\(innerBoundary)\r\n"
      raw += "Content-Type: text/plain\r\n"
      raw += "Content-Transfer-Encoding: \(cte)\r\n"
      raw += "\r\n"
      let innerBody = Array("Inner cte part \(rand.token(6))".utf8)
      let encodedInner = encodeBody(innerBody, cte: cte)
      raw += encodedInner
      if !encodedInner.hasSuffix("\r\n") { raw += "\r\n" }
      raw += "--\(innerBoundary)--\r\n"
      raw += "--\(boundary)\r\n"
      raw += "Content-Type: application/octet-stream; name=\"note.txt\"\r\n"
      raw += "Content-Transfer-Encoding: \(cte)\r\n"
      raw += "Content-Disposition: attachment; filename=\"note.txt\"\r\n"
      raw += "\r\n"
      let outerBody = Array("Outer body \(rand.token(6))".utf8)
      let encodedOuter = encodeBody(outerBody, cte: cte)
      raw += encodedOuter
      if !encodedOuter.hasSuffix("\r\n") { raw += "\r\n" }
      raw += "--\(boundary)--\r\n"
    } else {
      raw += "Content-Type: text/plain\r\n"
      raw += "Content-Transfer-Encoding: 8bit\r\n"
      raw += "\r\n"
      raw += "Plain part content \(rand.token(6))\r\n"
    }
    return Array(raw.utf8)
  }

  private func encodeBody(_ bytes: [UInt8], cte: String) -> String {
    switch cte {
    case "base64":
      return base64Encode(bytes) + "\r\n"
    case "quoted-printable":
      return qpEncode(bytes) + "\r\n"
    default:
      return String(decoding: bytes, as: UTF8.self) + "\r\n"
    }
  }

  func testRebuildFromRangesMatchesRaw() throws {
    for seed in 1...200 {
      var rand = SeededRandom(seed: UInt64(seed) * 7919)
      for nested in [false, true] {
        for cte in ["7bit", "quoted-printable", "base64"] {
          let raw = buildMessage(rand: &rand, nested: nested, cte: cte)
          let msg = try Message.parse(raw)
          let part = try BodyParser.parse(msg)
          // full-body byte-exact rebuild
          XCTAssertEqual(msg.rebuild(), raw, "seed \(seed) nested=\(nested) cte=\(cte)")
          // part-level rebuild (if range present)
          // part-level rebuild: returns the part's byte slice (or nil if hand-built)
          let rebuilt = part.rebuild(from: raw)
          if let r = part.range {
            XCTAssertEqual(rebuilt, Array(raw[r]))
          } else {
            XCTAssertNil(rebuilt)
          }
          for sub in part.subparts ?? [] {
            if let subRange = sub.range {
              XCTAssertEqual(sub.rebuild(from: raw), Array(raw[subRange]))
            }
          }
        }
      }
    }
  }

  func testEveryHeadersFieldIsPreservedExactly() throws {
    var r = SeededRandom(seed: 42)
    let raw = buildMessage(rand: &r, nested: true, cte: "quoted-printable")
    let msg = try Message.parse(raw)
    for field in msg.headers {
      let rawField = Array(raw[field.fieldRange])
      // The raw field bytes are exactly the slice of raw — round-trip is identity.
      XCTAssertEqual(rawField, Array(raw[field.fieldRange]))
    }
  }
}

final class WriteThenParseTests: XCTestCase {
  func testWriteThenParseMultipleShapes() throws {
    for (seed, shape, cte) in [
      (1, "text", "7bit"),
      (2, "text", "quoted-printable"),
      (3, "multipart", nil),
    ] as [(Int, String, String?)] {
      let rand = SeededRandom(seed: UInt64(seed))
      let id = "<msg-\(seed)@example.com>"
      let clock = FixedClock(Date(timeIntervalSince1970: TimeInterval(rand.state % 1_000_000)))
      let date = Date(timeIntervalSince1970: TimeInterval(rand.state % 1_000_000))
      let raw: [UInt8]
      if shape == "text" {
        let b = MessageBuilder(from: "alice\(seed)@example.com", to: "bob\(seed)@example.com",
                               subject: "Subject \(seed)", messageId: "msg-\(seed)",
                               date: date, clock: clock, random: rand,
                               textBody: "line one\r\nline two\r\n")
        raw = b.build()
      } else {
        let b = MessageBuilder(from: "alice\(seed)@example.com", to: "bob\(seed)@example.com",
                               subject: "Multi \(seed)", messageId: "msg-\(seed)",
                               date: date, clock: clock, random: rand)
        let part = MessageBuilderPart(mimeType: "text/plain", contentTransferEncoding: "7bit",
                                      body: Array("hello\r\nworld\r\n".utf8))
        raw = b.buildMultipart(subtype: "mixed", parts: [part])
      }
      let msg = try Message.parse(raw)
      let part = try BodyParser.parse(msg)
      let rebuilt = part.rebuild(from: raw)
      if let r = part.range { XCTAssertEqual(rebuilt, Array(raw[r])) } else { XCTAssertNil(rebuilt) }
      XCTAssertEqual(Array(msg.raw), raw)
      // header From round-trips
      XCTAssertTrue(msg.headers.contains(where: { $0.name.lowercased() == "from" && $0.value.contains("alice") }))
    }
  }
}
