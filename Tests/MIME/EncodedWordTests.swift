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

extension EncodedWordTests {
  func testEveryCharsetHasDecodingTest() throws {
    struct Case { let name: String; let bytes: [UInt8]; let expected: String }
    let cases: [Case] = [
      Case(name: "utf-8", bytes: [0xC3, 0xA9], expected: "é"),
      Case(name: "us-ascii", bytes: [0x41, 0x42], expected: "AB"),
      Case(name: "iso-8859-1", bytes: [0xE9], expected: "é"),
      Case(name: "iso-8859-2", bytes: [0xE8], expected: "č"),
      Case(name: "iso-8859-3", bytes: [0xE8], expected: "è"),
      Case(name: "iso-8859-4", bytes: [0xE8], expected: "č"),
      Case(name: "iso-8859-5", bytes: [0xE8], expected: "ш"),
      Case(name: "iso-8859-6", bytes: [0xE8], expected: "و"),
      Case(name: "iso-8859-7", bytes: [0xE8], expected: "θ"),
      Case(name: "iso-8859-8", bytes: [0xE8], expected: "ט"),
      Case(name: "iso-8859-9", bytes: [0xE8], expected: "è"),
      Case(name: "iso-8859-10", bytes: [0xE8], expected: "č"),
      Case(name: "iso-8859-11", bytes: [0xE8], expected: "่"),
      Case(name: "iso-8859-13", bytes: [0xE8], expected: "č"),
      Case(name: "iso-8859-14", bytes: [0xE8], expected: "è"),
      Case(name: "iso-8859-15", bytes: [0xE8], expected: "è"),
      Case(name: "iso-8859-16", bytes: [0xE8], expected: "è"),
      Case(name: "windows-1250", bytes: [0xE8], expected: "č"),
      Case(name: "windows-1251", bytes: [0xE8], expected: "и"),
      Case(name: "windows-1252", bytes: [0xE8], expected: "è"),
      Case(name: "windows-1253", bytes: [0xE8], expected: "θ"),
      Case(name: "windows-1254", bytes: [0xE8], expected: "è"),
      Case(name: "windows-1255", bytes: [0xE8], expected: "ט"),
      Case(name: "windows-1256", bytes: [0xE8], expected: "è"),
      Case(name: "windows-1257", bytes: [0xE8], expected: "č"),
      Case(name: "windows-1258", bytes: [0xE8], expected: "è"),
    ]
    for c in cases {
      XCTAssertEqual(MIMECharsetTables.decode(c.name, c.bytes), c.expected, c.name)
    }
  }
}

final class UTF16Tests: XCTestCase {
  func testUTF16WithBOM() {
    let le = [UInt8(0xFF), UInt8(0xFE), 0x6C, 0x00, 0x6F, 0x00, 0x6E, 0x00] // "lon"?
    // actual: bytes little-endian: 0x6C 0x00 -> 'l', 0x6F 0x00 -> 'o', 0x6E 0x00 -> 'n'
    let decoded = MIMECharsetTables.decode("utf-16", le)
    XCTAssertEqual(decoded, "lon")
  }
  func testUTF16BEWithBOM() {
    let be = [UInt8(0xFE), UInt8(0xFF), 0x00, 0x6C, 0x00, 0x6F, 0x00, 0x6E]
    XCTAssertEqual(MIMECharsetTables.decode("utf-16", be), "lon")
  }
  func testUTF16LENoBOM() {
    let le = [UInt8(0x6C), UInt8(0x00), UInt8(0x6F), UInt8(0x00), UInt8(0x6E), UInt8(0x00)]
    XCTAssertEqual(MIMECharsetTables.decode("utf-16le", le), "lon")
  }
  func testUTF16BENoBOM() {
    let be = [UInt8(0x00), UInt8(0x6C), UInt8(0x00), UInt8(0x6F), UInt8(0x00), UInt8(0x6E)]
    XCTAssertEqual(MIMECharsetTables.decode("utf-16be", be), "lon")
  }
  func testUTF16SurrogatePair() {
    // U+1F600 (😀) = high 0xD83D low 0xDE00; LE bytes: 3D D8 00 DE
    let le = [UInt8(0x3D), UInt8(0xD8), UInt8(0x00), UInt8(0xDE)]
    XCTAssertEqual(MIMECharsetTables.decode("utf-16le", le), "😀")
  }
}
