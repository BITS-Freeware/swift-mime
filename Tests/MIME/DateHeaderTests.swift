import Foundation
import XCTest

@testable import MIME

final class DateHeaderTests: XCTestCase {
  private func expect(
    _ value: String, _ year: Int, _ month: Int, _ day: Int,
    _ hour: Int, _ minute: Int, _ second: Int,
    offset: Int = 0, file: StaticString = #filePath,
    line: UInt = #line
  ) {
    do {
      let got = try DateHeaderParser.parse(value)
      var cal = Calendar(identifier: .gregorian)
      cal.timeZone = TimeZone(secondsFromGMT: offset)!
      let comps = cal.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: got.date)
      XCTAssertEqual(comps.year, year, file: file, line: line)
      XCTAssertEqual(comps.month, month, file: file, line: line)
      XCTAssertEqual(comps.day, day, file: file, line: line)
      XCTAssertEqual(comps.hour, hour, file: file, line: line)
      XCTAssertEqual(comps.minute, minute, file: file, line: line)
      XCTAssertEqual(comps.second, second, file: file, line: line)
    } catch {
      XCTFail("did not parse \(value): \(error)", file: file, line: line)
    }
  }

  func testRFC5322Example() {
    // RFC 5322 3.3 example.
    expect("20 Mar 1998 12:33:38 -0330", 1998, 3, 20, 12, 33, 38, offset: -3 * 3600 - 30 * 60)
  }

  func testObsoleteYear() {
    // Two-digit year, RFC 5322 3.3 obsolete.
    expect("20 Mar 98 12:33:38 -0330", 1998, 3, 20, 12, 33, 38, offset: -3 * 3600 - 30 * 60)
  }

  func testNamedZone() {
    expect("20 Mar 1998 12:33:38 EST", 1998, 3, 20, 12, 33, 38, offset: -5 * 3600)
  }

  func testDayName() {
    expect("Fri, 20 Mar 1998 12:33:38 -0330", 1998, 3, 20, 12, 33, 38, offset: -3 * 3600 - 30 * 60)
  }

  func testNumericOffsetColon() {
    expect("20 Mar 1998 12:33:38 -03:30", 1998, 3, 20, 12, 33, 38, offset: -3 * 3600 - 30 * 60)
  }

  func testNoSeconds() {
    expect("20 Mar 1998 12:33 -0330", 1998, 3, 20, 12, 33, 0, offset: -3 * 3600 - 30 * 60)
  }

  func testZulu() {
    expect("20 Mar 1998 12:33:38 Z", 1998, 3, 20, 12, 33, 38, offset: 0)
  }

  func testInvalid() {
    XCTAssertThrowsError(try DateHeaderParser.parse("not a date"))
    XCTAssertThrowsError(try DateHeaderParser.parse("20 Mar 1998"))
    XCTAssertThrowsError(try DateHeaderParser.parse(""))
  }
}
