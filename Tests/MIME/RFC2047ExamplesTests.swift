import XCTest

@testable import MIME

/// RFC 2047 section 8 examples. Address domains are example.com; the
/// encoded-word bodies and expected decoded text are unchanged.
final class RFC2047ExamplesTests: XCTestCase {
  private func mailboxes(_ s: String) throws -> [Mailbox] {
    guard case .mailboxes(let boxes) = try AddressList.parse(s) else {
      throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "expected mailboxes"])
    }
    return boxes
  }

  func testExample1From() throws {
    let boxes = try mailboxes("=?US-ASCII?Q?Keith_Moore?= <moore@example.com>")
    XCTAssertEqual(boxes.count, 1)
    XCTAssertEqual(boxes[0].name, "Keith Moore")
    XCTAssertEqual(boxes[0].address, "moore@example.com")
  }

  func testExample2To() throws {
    let boxes = try mailboxes("=?ISO-8859-1?Q?Keld_J=F8rn_Simonsen?= <keld@example.com>")
    XCTAssertEqual(boxes[0].name, "Keld Jørn Simonsen")
    XCTAssertEqual(boxes[0].address, "keld@example.com")
  }

  func testExample3CC() throws {
    let boxes = try mailboxes("=?ISO-8859-1?Q?Andr=E9?= Pirard <pirard@example.com>")
    XCTAssertEqual(boxes[0].name, "André Pirard")
    XCTAssertEqual(boxes[0].address, "pirard@example.com")
  }

  func testExample4Subject() throws {
    let s =
      "=?ISO-8859-1?B?SWYgeW91IGNhbiByZWFkIHRoaXMgeW8=?=\r\n =?ISO-8859-2?B?dSB1bmRlcnN0YW5kIHRoZSBleGFtcGxlLg==?="
    XCTAssertEqual(try EncodedWord.decode(s), "If you can read this you understand the example.")
  }

  func testExample5FromAndTo() throws {
    let boxes = try mailboxes("=?ISO-8859-1?Q?Olle_J=E4rnefors?= <ojarnef@example.com>")
    XCTAssertEqual(boxes[0].name, "Olle Järnefors")
    XCTAssertEqual(boxes[0].address, "ojarnef@example.com")

    let to = try mailboxes("ietf-822@example.com, ojarnef@example.com")
    XCTAssertEqual(to.map { $0.address }, ["ietf-822@example.com", "ojarnef@example.com"])
  }

  func testExample6FromAndTo() throws {
    let to = try mailboxes("Dave Crocker <dcrocker@example.com>")
    XCTAssertEqual(to[0].name, "Dave Crocker")
    XCTAssertEqual(to[0].address, "dcrocker@example.com")

    let cc = try mailboxes("ietf-822@example.com, paf@example.com")
    XCTAssertEqual(cc.map { $0.address }, ["ietf-822@example.com", "paf@example.com"])

    let from = try mailboxes("=?ISO-8859-1?Q?Patrik_F=E4ltstr=F6m?= <paf@example.com>")
    XCTAssertEqual(from[0].name, "Patrik Fältström")
    XCTAssertEqual(from[0].address, "paf@example.com")
  }

  func testExample7Message() throws {
    let boxes = try mailboxes("Nathaniel Borenstein (=?iso-8859-8?b?7eXs+SDv4SDp7Oj08A==?=) <nsb@example.com>")
    XCTAssertEqual(boxes[0].name, "Nathaniel Borenstein")
    XCTAssertEqual(boxes[0].address, "nsb@example.com")
  }

  // The structured-field-body examples (comment wrapping): whitespace
  // between adjacent encoded words is dropped, other whitespace kept.
  func testCommentExample1() throws {
    XCTAssertEqual(try EncodedWord.decode("(=?ISO-8859-1?Q?a?=)"), "(a)")
  }

  func testCommentExample2() throws {
    XCTAssertEqual(try EncodedWord.decode("(=?ISO-8859-1?Q?a?= b)"), "(a b)")
  }

  func testCommentExample3() throws {
    XCTAssertEqual(try EncodedWord.decode("(=?ISO-8859-1?Q?a?= =?ISO-8859-1?Q?b?=)"), "(ab)")
  }

  func testCommentExample4() throws {
    XCTAssertEqual(try EncodedWord.decode("(=?ISO-8859-1?Q?a?=  =?ISO-8859-1?Q?b?=)"), "(ab)")
  }

  func testCommentExample5Folded() throws {
    let s = "(=?ISO-8859-1?Q?a?=\r\n =?ISO-8859-1?Q?b?=)"
    XCTAssertEqual(try EncodedWord.decode(s), "(ab)")
  }

  func testCommentExample6() throws {
    XCTAssertEqual(try EncodedWord.decode("(=?ISO-8859-1?Q?a_b?=)"), "(a b)")
  }

  func testCommentExample7() throws {
    XCTAssertEqual(
      try EncodedWord.decode("(=?ISO-8859-1?Q?a?= =?ISO-8859-2?Q?_b?=)"), "(a b)")
  }
}
