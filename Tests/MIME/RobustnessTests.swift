import Foundation
import XCTest

@testable import MIME

/// M4 Done-when gate. Seeded 10,000-message round-trip and 10,000-mutation robustness.
final class RobustnessTests: XCTestCase {
  /// Deterministic xorshift RNG.
  struct Rng {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9e3779b97f4a7c15 : seed }
    mutating func next() -> UInt64 {
      state ^= state << 13
      state ^= state >> 7
      state ^= state << 17
      return state
    }
    mutating func nextInt(_ n: Int) -> Int {
      Int(next() % UInt64(n))
    }
  }

  private func randomMessage(_ rng: inout Rng) -> [UInt8] {
    var s = ""
    let subj = ["Hello", "World", "Test", "Message", "Example"]
    s += "From: alice@example.com\r\n"
    s += "Subject: \(subj[rng.nextInt(subj.count)])\r\n"
    s += "MIME-Version: 1.0\r\n"
    s += "Content-Type: text/plain; charset=utf-8\r\n"
    s += "\r\n"
    let lines = ["Hello world\r\n", "Line two\r\n", "Short.\r\n", "A longer line of text to test buffering\r\n", "Third line\r\n"]
    let count = 1 + rng.nextInt(5)
    for _ in 0..<count {
      s += lines[rng.nextInt(lines.count)]
    }
    return Array(s.utf8)
  }

  func testRandomRoundTrip() throws {
    var rng = Rng(seed: 0x1234_5678_9abc_def0)
    for i in 0..<10_000 {
      let msg = randomMessage(&rng)
      let m = try Message.parse(msg)
      XCTAssertEqual(m.raw.count, msg.count)
      XCTAssertEqual(Array(m.raw[m.bodyRange]), Array(msg[m.bodyRange]))
      let part = try BodyParser.parse(m)
      _ = try part.fullyDecoded()
      _ = part.subparts
      XCTAssertLessThanOrEqual(m.headers.count, 1000)
      _ = rng.next()
      _ = i
    }
  }

  func testMutationsDoNotCrash() throws {
    var rng = Rng(seed: 0xdead_beef_cafe_f00d)
    for _ in 0..<10_000 {
      let msg = randomMessage(&rng)
      // mutate 1-3 bytes
      var mutated = msg
      let mutations = 1 + rng.nextInt(3)
      for _ in 0..<mutations {
        guard !mutated.isEmpty else { break }
        let pos = rng.nextInt(mutated.count)
        mutated[pos] = UInt8(rng.nextInt(256))
      }
      // must never crash; may throw
      _ = try? Message.parse(mutated)
      if let m = try? Message.parse(mutated) {
        _ = try? BodyParser.parse(m)
      }
    }
  }
}
