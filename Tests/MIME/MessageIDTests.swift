import XCTest

@testable import MIME

final class MessageIDTests: XCTestCase {
  func testSingle() throws {
    let got = try MessageIDHeaderParser.parse("<abc123@example.com>")
    XCTAssertEqual(got.id, "<abc123@example.com>")
  }

  func testWithSpaces() throws {
    let got = try MessageIDHeaderParser.parse("  <abc123@example.com>  ")
    XCTAssertEqual(got.id, "<abc123@example.com>")
  }

  func testInvalid() {
    XCTAssertThrowsError(try MessageIDHeaderParser.parse("abc123@example.com"))
    XCTAssertThrowsError(try MessageIDHeaderParser.parse("<@>"))
    XCTAssertThrowsError(try MessageIDHeaderParser.parse("<abc@>"))
    XCTAssertThrowsError(try MessageIDHeaderParser.parse("<@example.com>"))
  }

  func testReferences() throws {
    let got = try MessageIDHeaderParser.parseReferences(
      "<a@example.com> <b@example.com> <c@example.com>")
    XCTAssertEqual(
      got.map { $0.id },
      ["<a@example.com>", "<b@example.com>", "<c@example.com>"])
  }

  func testReferencesInvalid() {
    XCTAssertThrowsError(try MessageIDHeaderParser.parseReferences("<a@example.com> notanid"))
  }
}
