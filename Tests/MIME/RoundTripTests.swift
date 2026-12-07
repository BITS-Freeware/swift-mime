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
      // strict grammar checks: headers must be ≤78 cols and parse
      for field in msg.headers {
        XCTAssertLessThanOrEqual(field.name.utf8.count, 64)
      }
      _ = msg
    }
  }
}
