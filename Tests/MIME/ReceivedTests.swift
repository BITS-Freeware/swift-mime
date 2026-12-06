import Foundation
import XCTest

@testable import MIME

final class ReceivedTests: XCTestCase {
  func testFull() throws {
    let got = try ReceivedHeaderParser.parse(
      "from a.example.com (a.example.com [192.0.2.1]) by b.example.com with ESMTP id m00001 for <c@example.com>; 21 May 2017 00:09:05 -0000"
    )
    XCTAssertEqual(got.from, "a.example.com")
    XCTAssertEqual(got.by, "b.example.com")
    XCTAssertEqual(got.with, "ESMTP")
    XCTAssertEqual(got.id, "m00001 for <c@example.com>")
  }

  func testDateOnly() throws {
    let got = try ReceivedHeaderParser.parse("21 May 2017 00:09:05 -0000")
    XCTAssertNil(got.from)
    XCTAssertNil(got.by)
    XCTAssertNil(got.with)
    XCTAssertNil(got.id)
  }

  func testInvalid() {
    XCTAssertThrowsError(try ReceivedHeaderParser.parse(""))
    XCTAssertThrowsError(try ReceivedHeaderParser.parse("from a.example.com"))
  }
}
