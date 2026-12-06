import XCTest

@testable import MIME

/// M2 tests: address-list parsing (RFC 5322 3.4), including display names,
/// quoted strings, comments, groups, and the obsolete forms.
final class AddressTests: XCTestCase {
  private func parse(_ s: String) throws -> AddressList {
    try AddressList.parse(s)
  }

  func testBareAddrSpec() throws {
    let l = try parse("jdoe@machine.example")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: nil, address: "jdoe@machine.example")]))
  }

  func testAngleAddr() throws {
    let l = try parse("<jdoe@machine.example>")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: nil, address: "jdoe@machine.example")]))
  }

  func testDisplayNameAndAngleAddr() throws {
    let l = try parse("John Doe <jdoe@machine.example>")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: "John Doe", address: "jdoe@machine.example")]))
  }

  func testQuotedDisplayName() throws {
    let l = try parse("\"Doe, John\" <jdoe@machine.example>")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: "Doe, John", address: "jdoe@machine.example")]))
  }

  func testCommentStrippedFromName() throws {
    let l = try parse("John Doe (the boss) <jdoe@machine.example>")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: "John Doe", address: "jdoe@machine.example")]))
  }

  func testMultipleMailboxes() throws {
    let l = try parse("John Doe <jdoe@machine.example>, Mary <mary@example.net>")
    XCTAssertEqual(
      l,
      .mailboxes([
        Mailbox(name: "John Doe", address: "jdoe@machine.example"),
        Mailbox(name: "Mary", address: "mary@example.net"),
      ]))
  }

  func testTrailingCommaTolerated() throws {
    // Obsolete: a trailing comma is allowed by lenient parsers.
    let l = try parse("a@example.com, b@example.com,")
    XCTAssertEqual(
      l,
      .mailboxes([
        Mailbox(name: nil, address: "a@example.com"),
        Mailbox(name: nil, address: "b@example.com"),
      ]))
  }

  func testGroup() throws {
    let l = try parse("friends: a@example.com, b@example.com;")
    XCTAssertEqual(
      l,
      .group(
        Group(
          name: "friends",
          mailboxes: [
            Mailbox(name: nil, address: "a@example.com"),
            Mailbox(name: nil, address: "b@example.com"),
          ])))
  }

  func testGroupWithDisplayNames() throws {
    let l = try parse("team: Alice <alice@example.com>, Bob <bob@example.org>;")
    XCTAssertEqual(
      l,
      .group(
        Group(
          name: "team",
          mailboxes: [
            Mailbox(name: "Alice", address: "alice@example.com"),
            Mailbox(name: "Bob", address: "bob@example.org"),
          ])))
  }

  func testQuotedDomain() throws {
    let l = try parse("<user@[127.0.0.1]>")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: nil, address: "user@[127.0.0.1]")]))
  }

  func testEmptyIsInvalid() {
    XCTAssertThrowsError(try parse(""))
  }

  func testMissingAngleCloseIsInvalid() {
    XCTAssertThrowsError(try parse("John <jdoe@machine.example"))
  }

  func testGarbageIsInvalid() {
    XCTAssertThrowsError(try parse(":::"))
  }

  func testLocalPartWithSpecials() throws {
    let l = try parse("first.last+tag@sub.example.com")
    XCTAssertEqual(l, .mailboxes([Mailbox(name: nil, address: "first.last+tag@sub.example.com")]))
  }
}
