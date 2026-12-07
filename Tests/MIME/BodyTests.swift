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

final class ContinuationTests: XCTestCase {
  func testContinuationReassembly() throws {
    let bytes = try Data(
      contentsOf: Bundle.module.url(
        forResource: "synthetic-param-continuations", withExtension: "eml", subdirectory: "Fixtures"
      )!)
    let msg = try Message.parse([UInt8](bytes))
    let t = try MIMETypeParser.parse(
      "application/octet-stream; filename*=0*us-ascii''%4D%6F%6E%74%68%5F%52%65%70%6F%72%74; filename*=1*us-ascii''%2D%4A%61%6E%2D%31%39%39%38"
    )
    XCTAssertEqual(t.parameters["filename"], "Month_Report-Jan-1998")
    XCTAssertNil(t.parameters["filename*"])
  }
}

final class ContentDispositionTests: XCTestCase {
  func testContentDispositionWithFilenameContinuation() throws {
    let bytes = try Data(
      contentsOf: Bundle.module.url(
        forResource: "synthetic-param-continuations", withExtension: "eml", subdirectory: "Fixtures"
      )!)
    let msg = try Message.parse([UInt8](bytes))
    let disposition = msg.headers.first { $0.name.lowercased() == "content-disposition" }!
    XCTAssertEqual(
      disposition.value,
      "attachment; filename*=0*us-ascii''%4D%6F%6E%74%68%5F%52%65%70%6F%72%74; filename*=1*us-ascii''%2D%4A%61%6E%2D%31%39%39%38"
    )
  }
}

final class RFC2231Tests: XCTestCase {
  func testRFC2231EncodedWords() throws {
    // RFC 2231 example with charset application; values percent-decoded.
    let t = try MIMETypeParser.parse(
      "application/octet-stream; name*=0*iso-8859-1''%E4%20filename; name*=1*iso-8859-1''%20suffix")
    XCTAssertEqual(t.parameters["name"], "ä filename suffix")
  }
}

extension RFC2231Tests {
  func testRFC2231NonLatinCharset() throws {
    // windows-1252 continuation: 0x93 = “
    let t = try MIMETypeParser.parse("application/octet-stream; name*=0*windows-1252''%93quoted")
    XCTAssertEqual(t.parameters["name"], "“quoted")
  }
}
