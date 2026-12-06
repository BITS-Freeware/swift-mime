import Foundation
import XCTest

@testable import MIME

final class EncodedWordWriterTests: XCTestCase {
  func testEncodeASCIIRoundTrip() throws {
    let value = "Hello World"
    let encoded = EncodedWord.encode(value)
    // Q-encoded: no special chars -> no expansion
    XCTAssertEqual(encoded, "=?utf-8?Q?Hello_World?=")
    XCTAssertEqual(try EncodedWord.decode(encoded), value)
  }

  func testEncodeWithSpaceAndSpecialChar() throws {
    let value = "a b=c"
    let encoded = EncodedWord.encode(value)
    XCTAssertEqual(try EncodedWord.decode(encoded), value)
  }

  func testEncodeNonASCII() throws {
    let value = "héllo"
    let encoded = EncodedWord.encode(value)
    XCTAssertEqual(try EncodedWord.decode(encoded), value)
  }

  func testDecodeLiteralNotEncoded() throws {
    XCTAssertEqual(try EncodedWord.decode("plain"), "plain")
  }
}
