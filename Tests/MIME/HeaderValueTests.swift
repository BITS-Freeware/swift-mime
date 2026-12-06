import XCTest

@testable import MIME

final class HeaderValueTests: XCTestCase {
  func testFrom() throws {
    let v = HeaderValue.parse(name: "From", value: "Alice <alice@example.com>")
    guard case .addressList(let list) = v else {
      return XCTFail("expected addressList, got \(v)")
    }
    guard case .mailboxes(let m) = list, m.count == 1 else {
      return XCTFail("expected one mailbox, got \(list)")
    }
    XCTAssertEqual(m[0].name, "Alice")
    XCTAssertEqual(m[0].address, "alice@example.com")
  }

  func testDate() throws {
    let v = HeaderValue.parse(name: "Date", value: "20 Mar 1998 12:33:38 -0330")
    guard case .date = v else { return XCTFail("expected date, got \(v)") }
  }

  func testMessageID() throws {
    let v = HeaderValue.parse(name: "Message-ID", value: "<abc@example.com>")
    guard case .messageID(let id) = v else {
      return XCTFail("expected messageID, got \(v)")
    }
    XCTAssertEqual(id.id, "<abc@example.com>")
  }

  func testReferences() throws {
    let v = HeaderValue.parse(name: "References", value: "<a@x.com> <b@x.com>")
    guard case .references(let refs) = v else {
      return XCTFail("expected references, got \(v)")
    }
    XCTAssertEqual(refs.count, 2)
  }

  func testSubjectIsText() {
    let v = HeaderValue.parse(name: "Subject", value: "Hello")
    XCTAssertEqual(v, .textHeader(TextHeader("Hello")))
  }

  func testBadAddressFallsBackToText() {
    let v = HeaderValue.parse(name: "From", value: "not an address")
    XCTAssertEqual(v, .text("not an address"))
  }
}
