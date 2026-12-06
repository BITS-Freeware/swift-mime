import Foundation
import XCTest

@testable import MIME

final class TextHeaderTests: XCTestCase {
  func testBasic() throws {
    let t = try TextHeaderParser.parse("Hello world")
    XCTAssertEqual(t.value, "Hello world")
  }

  func testEmpty() {
    XCTAssertThrowsError(try TextHeaderParser.parse(""))
    XCTAssertThrowsError(try TextHeaderParser.parse("   "))
  }

  func testNewline() {
    XCTAssertThrowsError(try TextHeaderParser.parse("a\nb"))
  }

  func testHeaderValueWiring() {
    XCTAssertEqual(
      HeaderValue.parse(name: "Subject", value: "Hi"),
      .textHeader(TextHeader("Hi")))
    XCTAssertEqual(
      HeaderValue.parse(name: "Keywords", value: "a b c"),
      .textHeader(TextHeader("a b c")))
    XCTAssertEqual(HeaderValue.parse(name: "Comments", value: ""), .text(""))
  }
}
