import Foundation
import XCTest

@testable import MIME

/// RFC 5322 Appendix A examples: parse the structured headers of the two
/// Appendix A fixtures and verify the values.
final class AppendixATests: XCTestCase {
  private func load(_ name: String) throws -> String {
    guard
      let url = Bundle.module.url(forResource: name, withExtension: "eml", subdirectory: "Fixtures")
    else {
      throw NSError(domain: "missing fixture", code: 1, userInfo: [NSLocalizedDescriptionKey: name])
    }
    return try String(contentsOf: url, encoding: .utf8)
  }

  func testA11() throws {
    let raw = try load("rfc5322-A.1.1")
    let field = try Message.parse(Array(raw.utf8)).headers.first(where: {
      $0.name.lowercased() == "from"
    })!
    guard case .addressList(let list) = HeaderValue.parse(name: "from", value: field.value) else {
      return XCTFail("expected addressList")
    }
    guard case .mailboxes(let boxes) = list else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(boxes.count, 1)
    XCTAssertEqual(boxes[0].name, "John Doe")
    XCTAssertEqual(boxes[0].address, "jdoe@machine.example")

    let to = try Message.parse(Array(raw.utf8)).headers.first(where: {
      $0.name.lowercased() == "to"
    })!
    guard case .addressList(let toList) = HeaderValue.parse(name: "to", value: to.value) else {
      return XCTFail("expected addressList")
    }
    guard case .mailboxes(let toBoxes) = toList else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(toBoxes[0].name, "Mary Smith")
    XCTAssertEqual(toBoxes[0].address, "mary@example.net")

    let subject = try Message.parse(Array(raw.utf8)).headers.first(where: {
      $0.name.lowercased() == "subject"
    })!
    XCTAssertEqual(
      HeaderValue.parse(name: "subject", value: subject.value),
      .textHeader(TextHeader("About the I-D")))
  }

  func testA12() throws {
    let raw = try load("rfc5322-A.1.2")
    let subject = try Message.parse(Array(raw.utf8)).headers.first(where: {
      $0.name.lowercased() == "subject"
    })!
    XCTAssertEqual(
      HeaderValue.parse(name: "subject", value: subject.value),
      .textHeader(TextHeader("Re: About the I-D")))
  }
}
