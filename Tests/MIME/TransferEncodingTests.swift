import Foundation
import XCTest

@testable import MIME

final class TransferEncodingTests: XCTestCase {
  func testBase64RoundTrip() throws {
    let original = Array("Hello, MIME!".utf8)
    let encoded = try TransferEncoding.encode("base64", original)
    XCTAssertEqual(String(decoding: encoded, as: UTF8.self), "SGVsbG8sIE1JTUUh")
    XCTAssertEqual(try TransferEncoding.decode("base64", encoded), original)
  }

  func testQuotedPrintableDecode() throws {
    let bytes = Array("Hello=20World=3D".utf8)
    XCTAssertEqual(try TransferEncoding.decode("quoted-printable", bytes), Array("Hello World=".utf8))
  }

  func testQuotedPrintableEncodeRoundTrip() throws {
    let original = Array("Hello=World\n".utf8)
    let encoded = try TransferEncoding.encode("quoted-printable", original)
    XCTAssertEqual(String(decoding: encoded, as: UTF8.self), "Hello=3DWorld\r\n")
    XCTAssertEqual(String(decoding: try TransferEncoding.decode("quoted-printable", encoded), as: UTF8.self), "Hello=World")
  }

  func testQuotedPrintableBareNewline() throws {
    let bytes = Array("a\nb".utf8)
    XCTAssertEqual(String(decoding: try TransferEncoding.decode("quoted-printable", bytes), as: UTF8.self), "ab")
  }

  func testPlainTransferEncoding() throws {
    let bytes = Array("plain text".utf8)
    XCTAssertEqual(try TransferEncoding.decode("7bit", bytes), bytes)
    XCTAssertEqual(try TransferEncoding.decode("8bit", bytes), bytes)
    XCTAssertEqual(try TransferEncoding.decode("binary", bytes), bytes)
  }

  func testUnknownEncodingThrows() {
    XCTAssertThrowsError(try TransferEncoding.decode("unknown", []))
    XCTAssertThrowsError(try TransferEncoding.encode("unknown", []))
  }

  func testUUEncodeRoundTrip() throws {
    // Known UUencoding of "hello world"
    let uu = Array([UInt8(43),UInt8(58),UInt8(38),UInt8(53),UInt8(76),UInt8(59),UInt8(38),UInt8(92),UInt8(64),UInt8(61),UInt8(86),UInt8(93),UInt8(82),UInt8(59),UInt8(38),UInt8(48),UInt8(32),UInt8(10)])
    let decoded = try TransferEncoding.decode("x-uuencode", uu)
    XCTAssertEqual(String(decoding: decoded, as: UTF8.self), "hello world")
  }
}

final class MIMEBodyDecodeTests: XCTestCase {
  func testBase64AttachmentDecodes() throws {
    let raw = "From: Alice <alice@example.com>\r\n"
      + "MIME-Version: 1.0\r\n"
      + "Content-Type: multipart/mixed; boundary=\"BOUNDARY\"\r\n"
      + "\r\n"
      + "--BOUNDARY\r\n"
      + "Content-Type: text/plain; charset=utf-8\r\n"
      + "\r\n"
      + "Hello Bob\r\n"
      + "\r\n"
      + "--BOUNDARY\r\n"
      + "Content-Type: application/octet-stream; name=\"note.txt\"\r\n"
      + "Content-Transfer-Encoding: base64\r\n"
      + "Content-Disposition: attachment; filename=\"note.txt\"\r\n"
      + "\r\n"
      + "SGVsbG8gQm9i\r\n"
      + "\r\n"
      + "--BOUNDARY--"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    let full = try part.fullyDecoded()
    XCTAssertEqual(full.mimeType, "multipart/mixed")
    let parts = try XCTUnwrap(full.subparts)
    XCTAssertEqual(parts.count, 2)
    XCTAssertEqual(parts[0].mimeType, "text/plain")
    XCTAssertEqual(String(decoding: parts[0].body, as: UTF8.self), "Hello Bob")
    XCTAssertEqual(parts[1].mimeType, "application/octet-stream")
    XCTAssertEqual(parts[1].filename, "note.txt")
    XCTAssertEqual(String(decoding: parts[1].body, as: UTF8.self), "Hello Bob")
  }

  func testParsedSinglePartIsIdentity() throws {
    let raw = "From: Alice <alice@example.com>\r\n"
      + "Content-Type: text/plain; charset=utf-8\r\n"
      + "\r\n"
      + "plain body\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    let full = try part.fullyDecoded()
    XCTAssertEqual(String(decoding: full.body, as: UTF8.self), "plain body\r\n")
  }
}

final class MIMEBodyErrorHandlingTests: XCTestCase {
  func testMultipartWithoutBoundaryThrows() {
    let raw = "From: Alice <alice@example.com>\r\n"
      + "Content-Type: multipart/mixed\r\n"
      + "\r\n"
      + "body\r\n"
    let message = try! Message.parse(Array(raw.utf8))
    XCTAssertThrowsError(try BodyParser.parse(message))
  }
}

final class MIMENestedMessageTests: XCTestCase {
  func testMessageRFC822Nesting() throws {
    let nested = "From: Alice <alice@example.com>\r\n"
      + "To: Bob <bob@example.com>\r\n"
      + "Subject: nested subject\r\n"
      + "\r\n"
      + "nested body\r\n"
    let raw = "From: Alice <alice@example.com>\r\n"
      + "Content-Type: multipart/mixed; boundary=\"BOUNDARY\"\r\n"
      + "\r\n"
      + "--BOUNDARY\r\n"
      + "Content-Type: message/rfc822\r\n"
      + "\r\n"
      + nested
      + "\r\n"
      + "--BOUNDARY--\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    let subparts = try XCTUnwrap(part.subparts)
    XCTAssertEqual(subparts[0].mimeType, "message/rfc822")
    let nestedMessage = try XCTUnwrap(try subparts[0].nestedMessage())
    let from = nestedMessage.headers.first { $0.name.lowercased() == "from" }
    XCTAssertEqual(from?.value, "Alice <alice@example.com>")
  }
}

final class MIMEPreambleEpilogueTests: XCTestCase {
  func testPreambleAndEpilogue() throws {
    let raw = "Content-Type: multipart/mixed; boundary=\"BOUNDARY\"\r\n"
      + "\r\n"
      + "This is the preamble\r\n"
      + "--BOUNDARY\r\n"
      + "Content-Type: text/plain\r\n"
      + "\r\n"
      + "part one\r\n"
      + "--BOUNDARY--\r\n"
      + "This is the epilogue\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    XCTAssertEqual(String(decoding: part.preamble ?? [], as: UTF8.self), "This is the preamble\r\n")
    XCTAssertEqual(String(decoding: part.epilogue ?? [], as: UTF8.self), "This is the epilogue\r\n")
  }
}

final class MIMEFilenameDispositionTests: XCTestCase {
  func testFilenameFromContentDispositionHeader() throws {
    let raw = "Content-Type: application/octet-stream\r\n"
      + "Content-Disposition: attachment; filename=\"report.pdf\"\r\n"
      + "\r\n"
      + "bytes\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let part = try BodyParser.parse(message)
    XCTAssertEqual(part.filename, "report.pdf")
  }
}

final class MIMELimitsTests: XCTestCase {
  func testTooManyPartsThrows() throws {
    let raw = "Content-Type: multipart/mixed; boundary=\"B\"\r\n"
      + "\r\n"
      + "--B\r\nContent-Type: text/plain\r\n\r\nbody\r\n"
      + "--B\r\nContent-Type: text/plain\r\n\r\nbody2\r\n"
      + "--B--\r\n"
    let message = try Message.parse(Array(raw.utf8))
    let limits = MIMELimits(maxParts: 2)
    XCTAssertThrowsError(try BodyParser.parse(message, limits: limits))
  }
}
