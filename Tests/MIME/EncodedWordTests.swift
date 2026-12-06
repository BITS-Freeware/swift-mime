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

extension EncodedWordTests {
  func testCharsetTablesISO8859x() throws {
    XCTAssertEqual(MIMECharsetTables.decode("iso-8859-2", [0xE8]), "č")
    XCTAssertEqual(MIMECharsetTables.decode("iso-8859-5", [0xC0]), "Р")
    XCTAssertEqual(MIMECharsetTables.decode("iso-8859-16", [0xB8]), "ž")
  }
  func testCharsetTablesWindows() throws {
    XCTAssertEqual(MIMECharsetTables.decode("windows-1252", [0x93]), "“")
    XCTAssertEqual(MIMECharsetTables.decode("windows-1251", [0xC0]), "А")
    XCTAssertEqual(MIMECharsetTables.decode("windows-1256", [0xD9]), "ظ")
  }
  func testCharsetAlias() throws {
    XCTAssertEqual(MIMECharsetTables.decode("latin-1", [0xE9]), "é")
    XCTAssertEqual(MIMECharsetTables.decode("cp1252", [0x93]), "“")
  }
  func testUnknownCharsetReturnsNil() {
    XCTAssertNil(MIMECharsetTables.decode("x-weird", [0x41]))
  }
  func testRFC2047ExampleB() throws {
    // RFC 2047 section 8 example (B encoding, ISO-8859-1).
    XCTAssertEqual(try EncodedWord.decode("=?ISO-8859-1?B?ZvZybWxh?="), "förmla")
  }
  func testRFC2047ExampleQ() throws {
    // RFC 2047 section 8 example (Q encoding).
    XCTAssertEqual(try EncodedWord.decode("=?ISO-8859-1?Q?J=F8rn_Simonsen?="), "Jørn Simonsen")
  }
}
