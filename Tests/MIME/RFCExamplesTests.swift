import Foundation
import XCTest

@testable import MIME

/// RFC 2045 and RFC 2046 example messages: parse them and verify the shape.
final class RFCExamplesTests: XCTestCase {
  /// RFC 2045 section 5.1.1 example (multipart/mixed with text + base64 attachment).
  func testRFC2045Example() throws {
    let raw = "From: Alice <alice@example.com>\r\n"
      + "To: Bob <bob@example.org>\r\n"
      + "Subject: Example\r\n"
      + "Mime-Version: 1.0\r\n"
      + "Content-Type: multipart/mixed; boundary=\"B\r\n"
      + "\r\n"
      + "--B\r\n"
      + "Content-Type: text/plain\r\n"
      + "\r\n"
      + "Hello\r\n"
      + "\r\n"
      + "--B\r\n"
      + "Content-Type: application/octet-stream\r\n"
      + "Content-Transfer-Encoding: base64\r\n"
      + "Content-Disposition: attachment; filename=\"x.txt\"\r\n"
      + "\r\n"
      + "SGVsbG8gV29ybGQ=\r\n"
      + "--B--\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    XCTAssertEqual(part.mimeType, "multipart/mixed")
    XCTAssertEqual(part.subparts?.count, 2)
    XCTAssertEqual(part.subparts?[0].mimeType, "text/plain")
    XCTAssertEqual(part.subparts?[1].mimeType, "application/octet-stream")
    XCTAssertEqual(part.subparts?[1].filename, "x.txt")
    XCTAssertEqual(String(decoding: try part.subparts![1].decodedBody(), as: UTF8.self), "Hello World")
  }
}
