import XCTest

@testable import MIME

final class EncodedWordTests: XCTestCase {
  func testDecodeBUTF8() throws {
    XCTAssertEqual(try EncodedWord.decode("=?utf-8?B?SGVsbG8=?="), "Hello")
  }
  func testDecodeQISO88591() throws {
    XCTAssertEqual(
      try EncodedWord.decode("=?ISO-8859-1?Q?Keld_J=F8rn_Simonsen?="), "Keld Jørn Simonsen")
  }
  func testAdjacentWords() throws {
    let s =
      "=?ISO-8859-1?B?SWYgeW91IGNhbiByZWFkIHRoaXMgeW8=?=\r\n =?ISO-8859-1?B?dSB1bmRlcnN0YW5kIHRoZSBleGFtcGxlLg==?="
    XCTAssertEqual(try EncodedWord.decode(s), "If you can read this you understand the example.")
  }
  func testNonEncodedLiteral() throws {
    XCTAssertEqual(try EncodedWord.decode("plain text"), "plain text")
  }
  func testMalformedInvalid() {
    XCTAssertThrowsError(try EncodedWord.decode("=?utf-8?B?not-base64!!!?="))
  }
  func testUnsupportedCharset() {
    XCTAssertThrowsError(try EncodedWord.decode("=?x-weird?B?aGVsbG8=?="))
  }
  func testUnderscoreAndEqualHex() throws {
    XCTAssertEqual(try EncodedWord.decode("=?ISO-8859-1?Q?a_b_c?="), "a b c")
    XCTAssertEqual(try EncodedWord.decode("=?ISO-8859-1?Q?Andr=E9?="), "André")
  }
}

extension EncodedWordTests {
  func testMailboxDisplayNameDecoded() throws {
    let b = try AddressList.parse("=?utf-8?B?QWxpY2U=?= <alice@example.com>")
    guard case .mailboxes(let mailboxes) = b else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(mailboxes[0].name, "Alice")
  }
}
