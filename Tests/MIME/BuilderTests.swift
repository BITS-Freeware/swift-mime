import Foundation
import XCTest

@testable import MIME

final class BuilderTests: XCTestCase {
  struct FixedClock: Clock {
    let d: Date
    init(_ d: Date) { self.d = d }
    func now() -> Date { d }
  }
  struct FixedRandom: RandomSource {
    func randomToken(_ length: Int) -> String { String(repeating: "a", count: length) }
  }

  func testSimpleBuilder() throws {
    let builder = MessageBuilder(from: "alice@example.com", to: "bob@example.org",
                                 subject: "Hi",
                                 date: Date(timeIntervalSince1970: 0),
                                 clock: FixedClock(Date(timeIntervalSince1970: 0)),
                                 random: FixedRandom(),
                                 textBody: "Line one\r\nLine two")
    let raw = builder.build()
    let m = try Message.parse(raw)
    XCTAssertEqual(m.headers.first(where: { $0.name.lowercased() == "from" })?.value, "alice@example.com")
    XCTAssertEqual(m.headers.first(where: { $0.name.lowercased() == "to" })?.value, "bob@example.org")
    XCTAssertEqual(m.headers.first(where: { $0.name.lowercased() == "subject" })?.value, "Hi")
    XCTAssertEqual(Array(m.raw[m.bodyRange]), Array("Line one\r\nLine two\r\n".utf8))
    _ = try BodyParser.parse(m)
  }
}
