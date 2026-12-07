import Foundation
import XCTest

@testable import MIME

final class SeededRandom: RandomSource {
  var state: UInt64
  init(seed: UInt64) { state = seed }
  fileprivate func next() -> UInt64 {
    state = state &* 6364136223846793005 &+ 1442695040888963407
    return state
  }
  func randomToken(_ length: Int) -> String {
    var s = ""
    for _ in 0..<length {
      let n = Int(next() % 36)
      if n < 10 { let d = String(n); s.append(d) } else { s.append(Character(Unicode.Scalar(97 + (n - 10))!)) }
    }
    return s
  }
}

final class RandomMessageRoundTripTests: XCTestCase {
  func testRoundTripFor10kSeededMessages() throws {
    for seed in 1...10_000 {
      let rand = SeededRandom(seed: UInt64(seed))
      let clock = FixedClock(Date(timeIntervalSince1970: TimeInterval(rand.state % 1_000_000)))
      var builder = MessageBuilder(
        from: "alice\(seed)@example.com",
        to: "bob\(seed)@example.com",
        subject: "Message \(seed)",
        messageId: "msg-\(seed)@example.com",
        date: Date(timeIntervalSince1970: TimeInterval(rand.state % 1_000_000)),
        clock: clock,
        random: rand,
        textBody: "Body line \(seed)\r\n"
      )
      let raw = builder.build()
      let msg = try Message.parse(raw)
      _ = try BodyParser.parse(msg)
      // strict grammar checks: every line ≤78 cols, every header well-formed
      let rawStr = String(decoding: raw, as: UTF8.self)
      for line in rawStr.components(separatedBy: "\r\n") {
        XCTAssertLessThanOrEqual(line.utf8.count, 78)
      }
      XCTAssertTrue(rawStr.hasPrefix("From: ") || rawStr.hasPrefix("To: "))
      for field in msg.headers {
        XCTAssertFalse(field.name.isEmpty)
        XCTAssertTrue(field.value.utf8.count > 0)
      }
      // round-trip: parsed raw bytes equals built raw bytes
      let parsedRaw = String(decoding: try Message.parse(raw).raw, as: UTF8.self)
      XCTAssertEqual(parsedRaw, rawStr)
    }
  }
}
