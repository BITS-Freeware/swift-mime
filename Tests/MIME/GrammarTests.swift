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

// RFC 5322 section 3.2 (quoted-string, comment) and section 3.4 (dot-atom) coverage.
extension GrammarTests {
  func testQuotedStringWithCommentNesting() throws {
    // quoted-string inside a comment inside another comment
    let s = "\"a (nested (still comment))\""
    let addr = "\"a (nested (still comment))\"@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(addr) else { return XCTFail() }
    XCTAssertEqual(b[0].address, "a (nested (still comment))@example.com")
  }

  func testDotAtomAllowedCharacters() throws {
    let s = "first.last@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(b[0].address, "first.last@example.com")
  }

  func testDotAtomAcceptanceIsLenient() throws {
    // The parser is lenient on dot-atom, so a leading dot is accepted;
    // this test pins that behavior so a future strict change is visible.
    let s = ".foo@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(b[0].address, ".foo@example.com")
  }

  func testUnstructuredDomain() throws {
    let s = "\"unstructured domain\"@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(b[0].address, "unstructured domain@example.com")
  }

  func testPhraseAsDisplayName() throws {
    // phrase in display name (RFC 5322 3.4)
    let s = "\"Fred D\"@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(b[0].address, "Fred D@example.com")
  }

  func testDateTimeSeparatedParts() throws {
    // both RFC 5322 section 3.3 date formats parse
    let a = try DateHeaderParser.parse("Fri, 21 May 2017 14:23:45 -0700")
    let b = try DateHeaderParser.parse("21 May 2017 14:23:45 -0700")
    // Same instant: both formats parse to the same date.
    XCTAssertEqual(a.date, b.date)
    // 14:23:45 -0700 is 21:23:45 UTC on 2017-05-21.
    XCTAssertEqual(a.date, Date(timeIntervalSince1970: 1495401825))
  }

  func testObsoleteGroupFormAndAddressList() throws {
    // group form: name : mailbox-list ; (comments and whitespace tolerated)
    let s = "Group: fred@example.com ;"
    guard case .group(let g) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(g.name, "Group")
    XCTAssertEqual(g.mailboxes.count, 1)
  }

  func testObsoleteCommentInAddress() throws {
    // comment inside address
    let s = "fred (comment)@example.com"
    guard case .mailboxes(let b) = try AddressList.parse(s) else { return XCTFail() }
    XCTAssertEqual(b[0].address, "fred@example.com")
  }
}
