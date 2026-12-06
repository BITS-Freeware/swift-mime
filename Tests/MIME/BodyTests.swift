import Foundation
import XCTest

@testable import MIME

final class BodyTests: XCTestCase {
  func testMIMETypeParsesParameters() throws {
    let t = try MIMETypeParser.parse("multipart/mixed; boundary=\"BOUNDARY123\"")
    XCTAssertEqual(t.type, "multipart/mixed")
    XCTAssertEqual(t.parameters["boundary"], "BOUNDARY123")
  }

  func testMIMETypeParsesUnquotedParameter() throws {
    let t = try MIMETypeParser.parse("text/html; charset=utf-8")
    XCTAssertEqual(t.parameters["charset"], "utf-8")
  }

  func testMIMETypeRejectsEmpty() {
    XCTAssertThrowsError(try MIMETypeParser.parse(""))
  }

  func testParseMultipartFixture() throws {
    let bytes = try Data(
      contentsOf: Bundle.module.url(
        forResource: "synthetic-multipart-mixed", withExtension: "eml", subdirectory: "Fixtures")!)
    let fixture = [UInt8](bytes)
    let message = try Message.parse(fixture)
    let part = try BodyParser.parse(message)
    XCTAssertEqual(part.mimeType, "multipart/mixed")
    XCTAssertEqual(part.parameters["boundary"], "BOUNDARY123")
    XCTAssertEqual(part.subparts?.count, 2)
    XCTAssertEqual(part.subparts?[0].mimeType, "text/plain")
    XCTAssertEqual(part.subparts?[0].parameters["charset"], "utf-8")
    XCTAssertEqual(part.subparts?[1].mimeType, "application/octet-stream")
    XCTAssertEqual(part.subparts?[1].filename, "note.txt")
    XCTAssertEqual(part.subparts?[1].contentTransferEncoding, "base64")
  }

  func testPartBodyIsPreserved() throws {
    let bytes = try Data(
      contentsOf: Bundle.module.url(
        forResource: "synthetic-multipart-mixed", withExtension: "eml", subdirectory: "Fixtures")!)
    let fixture = [UInt8](bytes)
    let message = try Message.parse(fixture)
    let part = try BodyParser.parse(message)
    let body = String(bytes: part.subparts?[0].body ?? [], encoding: .utf8)
    XCTAssertEqual(body, "Hello Bob, the attachment follows.")
  }

  func testFilenameFromNameParameter() throws {
    let t = try MIMETypeParser.parse("application/octet-stream; name=\"note.txt\"")
    XCTAssertEqual(t.parameters["name"], "note.txt")
  }
}
