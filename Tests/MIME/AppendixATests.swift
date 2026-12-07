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

// MARK: Additional Appendix A tests (M8)

final class AppendixAAdditionalTests: XCTestCase {
  private func load(_ name: String) throws -> String {
    guard
      let url = Bundle.module.url(forResource: name, withExtension: "eml", subdirectory: "Fixtures")
    else {
      throw NSError(domain: "missing fixture", code: 1, userInfo: [NSLocalizedDescriptionKey: name])
    }
    return try String(contentsOf: url, encoding: .utf8)
  }

  private func header(_ raw: String, _ name: String) throws -> HeaderField {
    try Message.parse(Array(raw.utf8)).headers.first(where: {
      $0.name.lowercased() == name
    })!
  }

  private func addresses(_ raw: String, _ name: String) throws -> AddressList {
    let h = try header(raw, name)
    guard case .addressList(let l) = HeaderValue.parse(name: name, value: h.value) else {
      throw NSError(domain: "test", code: 1)
    }
    return l
  }

  func testA13() throws {
    let raw = try load("rfc5322-A.1.3")
    let to = try addresses(raw, "to")
    guard case .group(let g) = to else { return XCTFail("expected group") }
    XCTAssertEqual(g.name, "A Group")
    XCTAssertEqual(g.mailboxes.count, 3)
    XCTAssertEqual(g.mailboxes[0].name, "Ed Jones")
    XCTAssertEqual(g.mailboxes[0].address, "c@a.test")
    XCTAssertEqual(g.mailboxes[1].address, "joe@where.test")
    XCTAssertEqual(g.mailboxes[2].name, "John")
    XCTAssertEqual(g.mailboxes[2].address, "jdoe@one.test")
    let cc = try addresses(raw, "cc")
    guard case .group(let gc) = cc else { return XCTFail("expected group") }
    XCTAssertEqual(gc.name, "Undisclosed recipients")
    XCTAssertEqual(gc.mailboxes.count, 0)
  }

  func testA21() throws {
    let raw = try load("rfc5322-A.2.1")
    let to = try addresses(raw, "to")
    guard case .mailboxes(let boxes) = to else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(boxes[0].name, "Mary Smith")
    XCTAssertEqual(boxes[0].address, "mary@example.net")
  }

  func testA22() throws {
    let raw = try load("rfc5322-A.2.2")
    let replyTo = try addresses(raw, "reply-to")
    guard case .mailboxes(let boxes) = replyTo else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(boxes[0].name, "Mary Smith: Personal Account")
    XCTAssertEqual(boxes[0].address, "smith@home.example")
    let inReplyTo = try header(raw, "in-reply-to")
    guard case .messageID(let id) = HeaderValue.parse(name: "in-reply-to", value: inReplyTo.value) else {
      return XCTFail("expected messageID")
    }
    XCTAssertEqual(id.id, "<1234@local.machine.example>")
    let refs = try header(raw, "references")
    guard case .references(let ids) = HeaderValue.parse(name: "references", value: refs.value) else {
      return XCTFail("expected references")
    }
    XCTAssertEqual(ids.count, 1)
    XCTAssertEqual(ids[0].id, "<1234@local.machine.example>")
  }

  func testA23() throws {
    let raw = try load("rfc5322-A.2.3")
    let to = try addresses(raw, "to")
    guard case .mailboxes(let boxes) = to else { return XCTFail("expected mailboxes") }
    XCTAssertEqual(boxes[0].name, "Mary Smith: Personal Account")
    XCTAssertEqual(boxes[0].address, "smith@home.example")
    let refs = try header(raw, "references")
    guard case .references(let ids) = HeaderValue.parse(name: "references", value: refs.value) else {
      return XCTFail("expected references")
    }
    XCTAssertEqual(ids.count, 2)
  }

  func testA3() throws {
    let raw = try load("rfc5322-A.3")
    let from = try header(raw, "resent-from")
    guard case .addressList(.mailboxes(let f)) = HeaderValue.parse(name: "resent-from", value: from.value) else {
      return XCTFail("expected mailboxes")
    }
    XCTAssertEqual(f[0].name, "Mary Smith")
    XCTAssertEqual(f[0].address, "mary@example.net")
    let rd = try header(raw, "resent-date")
    guard case .date = HeaderValue.parse(name: "resent-date", value: rd.value) else {
      return XCTFail("expected date")
    }
    let msgid = try header(raw, "resent-message-id")
    XCTAssertEqual(msgid.value.trimmingCharacters(in: .whitespacesAndNewlines), "<78910@example.net>")
  }

  func testA4() throws {
    let raw = try load("rfc5322-A.4")
    let parsed = try Message.parse(Array(raw.utf8))
    let received = parsed.headers.filter { $0.name.lowercased() == "received" }
    XCTAssertEqual(received.count, 2)
  }

  func testA5() throws {
    let raw = try load("rfc5322-A.5")
    let parsed = try Message.parse(Array(raw.utf8))
    let from = parsed.headers.first(where: { $0.name.lowercased() == "from" })!
    guard case .addressList(.mailboxes(let boxes)) = HeaderValue.parse(name: "from", value: from.value) else {
      return XCTFail("expected mailboxes")
    }
    XCTAssertEqual(boxes[0].name, "Pete")
    XCTAssertEqual(boxes[0].address, "pete@silly.test")
  }
}

final class AppendixAObsoleteTests: XCTestCase {
  private func load(_ name: String) throws -> String {
    guard
      let url = Bundle.module.url(forResource: name, withExtension: "eml", subdirectory: "Fixtures")
    else {
      throw NSError(domain: "missing fixture", code: 1, userInfo: [NSLocalizedDescriptionKey: name])
    }
    return try String(contentsOf: url, encoding: .utf8)
  }

  func testA61() throws {
    let raw = try load("rfc5322-A.6.1")
    let parsed = try Message.parse(Array(raw.utf8))
    // Obsolete route addresses are accepted as text rather than crashing.
    XCTAssertNotNil(parsed.headers.first(where: { $0.name.lowercased() == "to" }))
    let from = parsed.headers.first(where: { $0.name.lowercased() == "from" })!
    guard case .addressList(.mailboxes(let f)) = HeaderValue.parse(name: "from", value: from.value) else {
      return XCTFail("expected mailboxes")
    }
    XCTAssertEqual(f[0].name, "Joe Q. Public")
    XCTAssertEqual(f[0].address, "john.q.public@example.com")
  }

  func testA62() throws {
    let raw = try load("rfc5322-A.6.2")
    let parsed = try Message.parse(Array(raw.utf8))
    let date = parsed.headers.first(where: { $0.name.lowercased() == "date" })!
    guard case .date(let d) = HeaderValue.parse(name: "date", value: date.value) else {
      return XCTFail("expected date")
    }
    XCTAssertEqual(d.raw, "21 Nov 97 09:55:06 GMT")
  }

  func testA63() throws {
    let raw = try load("rfc5322-A.6.3")
    let parsed = try Message.parse(Array(raw.utf8))
    // Obsolete white space/comments in addresses and msg-ids must not crash.
    XCTAssertNotNil(parsed.headers.first(where: { $0.name.lowercased() == "to" }))
    XCTAssertNotNil(parsed.headers.first(where: { $0.name.lowercased() == "date" }))
    XCTAssertNotNil(parsed.headers.first(where: { $0.name.lowercased() == "message-id" }))
  }
}
