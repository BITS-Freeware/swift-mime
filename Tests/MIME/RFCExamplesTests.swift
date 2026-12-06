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

final class RFC2046SubtypesTests: XCTestCase {
  private func parsePart(_ raw: String) throws -> MIMEPart {
    let message = try Message.parse(Array(raw.utf8))
    return try BodyParser.parse(message)
  }

  func testMultipartDigest() throws {
    let raw = "Content-Type: multipart/digest; boundary=\"DX\r\n"
      + "\r\n"
      + "--DX\r\nContent-Type: text/plain\r\n\r\nDigest body\r\n"
      + "--DX--\r\n"
    let part = try parsePart(raw)
    XCTAssertEqual(part.mimeType, "multipart/digest")
    XCTAssertEqual(part.subparts?.count, 1)
  }

  func testMultipartRelated() throws {
    let raw = "Content-Type: multipart/related; boundary=\"R\r\n"
      + "\r\n"
      + "--R\r\nContent-Type: text/html\r\n\r\n<html>\r\n"
      + "--R\r\nContent-Type: text/plain\r\n\r\nRelated body\r\n"
      + "--R--\r\n"
    let part = try parsePart(raw)
    XCTAssertEqual(part.mimeType, "multipart/related")
    XCTAssertEqual(part.subparts?.count, 2)
  }

  func testMultipartParallel() throws {
    let raw = "Content-Type: multipart/parallel; boundary=\"P\r\n"
      + "\r\n"
      + "--P\r\nContent-Type: text/plain\r\n\r\nOne\r\n"
      + "--P\r\nContent-Type: text/plain\r\n\r\nTwo\r\n"
      + "--P--\r\n"
    let part = try parsePart(raw)
    XCTAssertEqual(part.mimeType, "multipart/parallel")
    XCTAssertEqual(part.subparts?.count, 2)
  }
}
