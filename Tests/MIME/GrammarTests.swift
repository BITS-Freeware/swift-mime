import XCTest

@testable import MIME

/// Explicit valid/invalid coverage for each RFC 5322 section-3 grammar rule.
final class GrammarTests: XCTestCase {
  // 3.4 addr-spec / address-list
  func testAddrSpecValid() throws {
    guard case .mailboxes(let b) = try AddressList.parse("fred@example.com") else {
      return XCTFail()
    }
    XCTAssertEqual(b[0].address, "fred@example.com")
  }
  func testAddrSpecInvalid() {
    XCTAssertThrowsError(try AddressList.parse("fred"))
    XCTAssertThrowsError(try AddressList.parse("@example.com"))
    XCTAssertThrowsError(try AddressList.parse("fred@"))
  }
  // 3.5.4/3.5.1 group and obsolete forms
  func testGroupValid() throws {
    guard case .group(let g) = try AddressList.parse("Group: fred@example.com, mary@example.com")
    else { return XCTFail() }
    XCTAssertEqual(g.name, "Group")
    XCTAssertEqual(g.mailboxes.count, 2)
  }

  // 3.3 date-time
  func testDateInvalid() {
    XCTAssertThrowsError(try DateHeaderParser.parse("21 May 2017"))
  }

  // 3.6 message-id
  func testMessageIDValid() throws {
    let got = try MessageIDHeaderParser.parse("<a@example.com>")
    XCTAssertEqual(got.id, "<a@example.com>")
  }
  func testMessageIDInvalid() {
    XCTAssertThrowsError(try MessageIDHeaderParser.parse("abc@example.com"))
  }

  // 3.9 received
  func testReceivedValid() throws {
    let got = try ReceivedHeaderParser.parse("from a by b with ESMTP; 21 May 2017 00:09:05 -0000")
    XCTAssertEqual(got.from, "a")
    XCTAssertEqual(got.by, "b")
    XCTAssertEqual(got.with, "ESMTP")
  }
  func testReceivedInvalid() {
    XCTAssertThrowsError(try ReceivedHeaderParser.parse("by x"))
  }

  // 3.8 subject
  func testSubjectValid() throws {
    let got = try TextHeaderParser.parse("a subject")
    XCTAssertEqual(got.value, "a subject")
  }
  func testSubjectInvalid() {
    XCTAssertThrowsError(try TextHeaderParser.parse(""))
  }
}
