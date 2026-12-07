import XCTest
@testable import MIME

final class ReadmeTests: XCTestCase {
  func testParseExample() throws {
    let bytes = Array("From: alice@example.com\r\nSubject: Hello\r\n\r\nBody".utf8)
    let message = try Message.parse(bytes)
    let names = message.headers.map { $0.name }
    XCTAssertEqual(names, ["From", "Subject"])
    XCTAssertEqual(message.headers[0].structuredValue, .addressList(try AddressList.parse("alice@example.com")))
  }

  func testStructuredValuePlainTextFallback() throws {
    let message = try Message.parse(Array("X-Weird: 42\r\n\r\n".utf8))
    XCTAssertEqual(message.headers[0].structuredValue, .text("42"))
  }

  func testBuildExample() throws {
    let bytes = MessageBuilder(from: "alice@example.com", to: "bob@example.com",
                              subject: "Hello", textBody: "Hi Bob\r\n").build()
    XCTAssertTrue(bytes.contains(0x48))
    let message = try Message.parse(bytes)
    _ = message
    XCTAssertFalse(message.headers.isEmpty)
    XCTAssertTrue(bytes.contains(0x48))
  }

  func testMultipartExample() throws {
    var bytes = Array("From: a@example.com\r\nSubject: t\r\nContent-Type: multipart/mixed; boundary=BB\r\n\r\n--BB\r\nContent-Type: text/plain\r\n\r\nhello\r\n--BB--\r\n".utf8)
    let message = try Message.parse(bytes)
    let part = try BodyParser.parse(message)
    XCTAssertTrue(part.mimeType.hasPrefix("multipart/"))
    XCTAssertEqual(part.subparts?.count, 1)
  }

  func testEncodedWordExample() throws {
    let decoded = try EncodedWord.decode("=?UTF-8?Q?Hello?=")
    XCTAssertEqual(decoded, "Hello")
    XCTAssertTrue(EncodedWord.encode("Hi", charset: "utf-8").hasPrefix("=?"))
  }

  func testFullDecodeExample() throws {
    let bytes = Array("From: a@example.com\r\nContent-Type: text/plain\r\nContent-Transfer-Encoding: base64\r\n\r\nSGVsbG8=".utf8)
    let part = try BodyParser.parse(try Message.parse(bytes))
    XCTAssertEqual(String(decoding: try part.decodedBody(), as: UTF8.self), "Hello")
  }
}
