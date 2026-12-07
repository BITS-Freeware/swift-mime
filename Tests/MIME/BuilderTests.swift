import Foundation
import XCTest

@testable import MIME

struct FixedClock: Clock {
  let d: Date
  init(_ d: Date) { self.d = d }
  func now() -> Date { d }
}
struct FixedRandom: RandomSource {
  func randomToken(_ length: Int) -> String { String(repeating: "a", count: length) }
}
final class BuilderTests: XCTestCase {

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

final class MessageBuilderTests: XCTestCase {
  func testFoldHeaderShort() {
    XCTAssertEqual(MessageBuilder.foldHeader("Subject", "Hi"), "Subject: Hi")
  }
  func testFoldHeaderLong() {
    let long = String(repeating: "a", count: 100)
    let folded = MessageBuilder.foldHeader("Subject", long)
    for line in folded.components(separatedBy: "\r\n") {
      XCTAssertLessThanOrEqual(line.utf8.count, 78)
    }
  }
  func testFoldHeaderUnfoldsBack() {
    let long = String(repeating: "ab ", count: 30).trimmingCharacters(in: .whitespaces)
    let folded = MessageBuilder.foldHeader("Subject", long)
    let unfolded = folded.replacingOccurrences(of: "\r\n ", with: "")
    XCTAssertTrue(unfolded.contains(String(long.prefix(20))))
  }
}

final class MultipartBuilderTests: XCTestCase {
  func testMultipartRoundTrip() throws {
    let fakeRandom = FixedRandom()
    var b = MessageBuilder(
      from: "alice@example.com",
      to: "bob@example.com",
      subject: "Multipart test",
      date: Date(timeIntervalSince1970: 0),
      clock: FixedClock(Date(timeIntervalSince1970: 0)),
      random: fakeRandom,
      textBody: ""
    )
    let part = MessageBuilderPart(mimeType: "text/plain", body: Array("Hello multipart".utf8))
    let raw = b.buildMultipart(subtype: "mixed", parts: [part])
    let msg = try Message.parse(raw)
    let parsed = try BodyParser.parse(msg)
    XCTAssertEqual(parsed.subparts?.count, 1)
    XCTAssertEqual(parsed.subparts?.first?.mimeType, "text/plain")
    XCTAssertEqual(parsed.subparts?.first?.body, Array("Hello multipart".utf8))
  }

  func testMultipartWithAttachment() throws {
    var b = MessageBuilder(
      from: "alice@example.com",
      to: "bob@example.com",
      subject: "With attachment",
      date: Date(timeIntervalSince1970: 0),
      clock: FixedClock(Date(timeIntervalSince1970: 0)),
      random: FixedRandom(),
      textBody: ""
    )
    let part = MessageBuilderPart(
      mimeType: "application/pdf",
      parameters: ["name": "report.pdf"],
      body: Array([0x25, 0x50, 0x44, 0x46]),  // %PDF
      headers: [(name: "Content-Disposition", value: "attachment; filename=\"report.pdf\"")]
    )
    let raw = b.buildMultipart(subtype: "mixed", parts: [part])
    let msg = try Message.parse(raw)
    let parsed = try BodyParser.parse(msg)
    XCTAssertEqual(parsed.subparts?.count, 1)
    XCTAssertEqual(parsed.subparts?.first?.filename, "report.pdf")
  }
}

final class MultipartHTMLTests: XCTestCase {
  func testMultipartHTMLWithText() throws {
    var b = MessageBuilder(
      from: "alice@example.com",
      to: "bob@example.com",
      subject: "HTML test",
      date: Date(timeIntervalSince1970: 0),
      clock: FixedClock(Date(timeIntervalSince1970: 0)),
      random: FixedRandom(),
      textBody: ""
    )
    let text = MessageBuilderPart(mimeType: "text/plain", body: Array("plain version".utf8))
    let html = MessageBuilderPart(mimeType: "text/html", body: Array("<p>html version</p>".utf8))
    let raw = b.buildMultipart(subtype: "alternative", parts: [text, html])
    let msg = try Message.parse(raw)
    let parsed = try BodyParser.parse(msg)
    XCTAssertEqual(parsed.subparts?.count, 2)
    XCTAssertEqual(parsed.subparts?[0].mimeType, "text/plain")
    XCTAssertEqual(parsed.subparts?[1].mimeType, "text/html")
  }
}
