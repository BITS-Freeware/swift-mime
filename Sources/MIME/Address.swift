/// A mailbox: a display name (optional) and an address (RFC 5322 3.4).
public struct Mailbox: Sendable, Equatable {
  /// The display name, if present.
  public var name: String?
  /// The address, if present.
  public var address: String?
}

/// A group of mailboxes with a group name (RFC 5322 3.4).
public struct Group: Sendable, Equatable {
  /// The group name.
  public var name: String
  /// The mailboxes in the group.
  public var mailboxes: [Mailbox]
}

/// A parsed address-list value: either a list of mailboxes or a group.
public enum AddressList: Sendable, Equatable {
  /// A comma-separated list of mailboxes.
  case mailboxes([Mailbox])
  /// A named group of mailboxes.
  case group(Group)
}

/// Errors returned by the address parser.
public enum AddressError: Error, Equatable, Sendable {
  /// The input does not contain a valid address-list.
  case invalid
}

extension AddressList {
  /// Parse an address-list from an unfolded header value.
  ///
  /// Accepts the RFC 5322 `address` and `address-list` productions plus the
  /// obsolete `obs-` forms. Comments are stripped from display names.
  public static func parse(_ value: String) throws -> AddressList {
    // A group is "name : mailbox-list ;". The name is a phrase with no
    // top-level ':' or ';'. A ':' outside quotes and comments can only be a
    // group separator, so its presence means this is a group.
    if let colon = topLevelIndex(of: ":", in: value) {
      let name = String(value[value.startIndex..<colon])
      var rest = Cursor(String(value[value.index(after: colon)...]))
      // An empty group (e.g. "Undisclosed recipients:;") is valid: skip
      // comments and whitespace, then expect ';' (or end).
      // Obsolete form: comments and folding whitespace are allowed inside
      // addresses and around group separators.
      while true {
        rest.skipWSP()
        if rest.current == "(" { try skipComment(&rest); continue }
        break
      }
      var list: [Mailbox] = []
      if rest.current != ";", rest.current != nil {
        list = try parseMailboxList(&rest)
      }
      // Skip trailing comments/whitespace before the terminating ';'.
      while true {
        rest.skipWSP()
        if rest.current == "(" { try skipComment(&rest); continue }
        break
      }
      rest.match(";")
      rest.skipWSP()
      // Ignore any trailing comment after the ';'.
      while rest.current == "(" { try skipComment(&rest); rest.skipWSP() }
      guard rest.done else { throw AddressError.invalid }
      return .group(Group(name: trimWSP(name), mailboxes: list))
    }
    var c = Cursor(value)
    let list = try parseMailboxList(&c)
    guard !list.isEmpty else { throw AddressError.invalid }
    c.skipWSP()
    guard c.done else { throw AddressError.invalid }
    return .mailboxes(list)
  }

  private static func parseMailboxList(_ c: inout Cursor) throws -> [Mailbox] {
    var list: [Mailbox] = []
    repeat {
      c.skipWSP()
      // A trailing comma (or end of input) after a comma is tolerated.
      if c.current == nil || c.current == "," { break }
      list.append(try parseMailbox(&c))
      c.skipWSP()
      if !c.match(",") { break }
    } while true
    return list
  }

  private static func parseMailbox(_ c: inout Cursor) throws -> Mailbox {
    // A mailbox is either a display-name followed by an angle-addr, or a
    // bare addr-spec, or an angle-addr.
    if c.current == "<" {
      return try parseAngleAddr(&c)
    }
    // Parse a display name (a phrase of words / quoted-strings / comments)
    // up to '<', ',' or end. A word is a run of atext, which never contains
    // '@', so hitting '@' means this is a bare addr-spec, not a name.
    var name = ""
    var haveName = false
    while true {
      c.skipWSP()
      if c.current == "<" || c.current == "," || c.current == ";" || c.current == nil { break }
      if c.current == "@" {
        // Bare addr-spec: the name collected so far is the local-part.
        let local = trimWSP(name)
        guard !local.isEmpty else { throw AddressError.invalid }
        _ = c.match("@")
        let domain = try parseDomain(&c)
        return Mailbox(name: nil, address: local + "@" + domain)
      }
      if c.current == "(" {
        try skipComment(&c)
        continue
      }
      if c.current == "\"" {
        name += try parseQuotedString(&c)
        haveName = true
        continue
      }
      var word = ""
      while let ch = c.current, isAtext(ch), ch != "(" {
        word.append(ch)
        c.advance()
      }
      if word.isEmpty {
        throw AddressError.invalid
      }
      if !name.isEmpty { name.append(" ") }
      name += word
      haveName = true
    }
    c.skipWSP()
    guard c.match("<") else {
      // No angle-addr and no '@': a bare addr-spec was already handled
      // above, so reaching here means there is nothing to parse.
      throw AddressError.invalid
    }
    let addr = try parseAddrSpec(&c)
    guard c.match(">") else { throw AddressError.invalid }
    let displayName = haveName ? trimWSP(name) : nil
    let decodedName: String? = displayName.flatMap { try? EncodedWord.decode($0) }
    return Mailbox(name: (decodedName?.isEmpty == true ? nil : decodedName), address: addr)
  }

  private static func parseAngleAddr(_ c: inout Cursor) throws -> Mailbox {
    _ = c.match("<")
    // An angle-addr is just an addr-spec (RFC 5322 3.4); it does not carry
    // a display name.
    let addr = try parseAddrSpec(&c)
    guard c.match(">") else { throw AddressError.invalid }
    return Mailbox(name: nil, address: addr)
  }

  private static func parseAddrSpec(_ c: inout Cursor) throws -> String {
    var local = ""
    while let ch = c.current {
      if ch == " " || ch == "\t" { c.advance(); continue }
      if ch == "(" { try skipComment(&c); continue }
      if ch == "@" { break }
      guard isLocalPartChar(ch) else { break }
      local.append(ch)
      c.advance()
    }
    guard c.match("@") else { throw AddressError.invalid }
    let domain = try parseDomain(&c)
    return local + "@" + domain
  }

  private static func parseDomain(_ c: inout Cursor) throws -> String {
    if c.current == "\"" {
      return try parseQuotedString(&c)
    }
    var domain = ""
    while let d = c.current {
      if d == " " || d == "\t" { c.advance(); continue }
      if d == "(" { try skipComment(&c); continue }
      if d == ">" || d == "," || d == ";" { break }
      guard isDomainChar(d) else { break }
      domain.append(d)
      c.advance()
    }
    guard !domain.isEmpty else { throw AddressError.invalid }
    return domain
  }

  private static func parseQuotedString(_ c: inout Cursor) throws -> String {
    _ = c.match("\"")
    var s = ""
    while let ch = c.current {
      if ch == "\"" {
        c.advance()
        return s
      }
      if ch == "\\" {
        c.advance()
        if let esc = c.current {
          s.append(esc)
          c.advance()
        }
        continue
      }
      s.append(ch)
      c.advance()
    }
    throw AddressError.invalid
  }

  private static func skipComment(_ c: inout Cursor) throws {
    _ = c.match("(")
    var depth = 1
    while depth > 0 {
      guard let ch = c.current else { throw AddressError.invalid }
      if ch == "\\" {
        c.advance()
        c.advance()
        continue
      }
      if ch == "(" { depth += 1 }
      if ch == ")" { depth -= 1 }
      c.advance()
    }
  }

  private static func isAtext(_ ch: Character) -> Bool {
    guard let v = ch.asciiValue else { return false }
    return (0x21...0x7E).contains(v) && v != 0x40 && v != 0x3C && v != 0x3E
  }

  private static func isLocalPartChar(_ ch: Character) -> Bool {
    guard let v = ch.asciiValue else { return false }
    return (0x21...0x7E).contains(v) && v != 0x40 && v != 0x3C && v != 0x3E && v != 0x22
      && v != 0x28 && v != 0x29
  }

  private static func isDomainChar(_ ch: Character) -> Bool {
    guard let v = ch.asciiValue else { return false }
    return (0x21...0x7E).contains(v) && v != 0x3C && v != 0x3E
  }

  /// Find the index of the first occurrence of `target` that is outside of
  /// any quoted-string or comment. Returns nil if none exists.
  private static func topLevelIndex(of target: Character, in s: String) -> String.Index? {
    var i = s.startIndex
    var inQuotes = false
    var commentDepth = 0
    while i < s.endIndex {
      let ch = s[i]
      if inQuotes {
        if ch == "\\" {
          i = s.index(after: i)
          if i < s.endIndex { i = s.index(after: i) }
          continue
        }
        if ch == "\"" { inQuotes = false }
      } else if commentDepth > 0 {
        if ch == "\\" {
          i = s.index(after: i)
          if i < s.endIndex { i = s.index(after: i) }
          continue
        }
        if ch == "(" { commentDepth += 1 }
        if ch == ")" { commentDepth -= 1 }
      } else {
        if ch == "\"" {
          inQuotes = true
        } else if ch == "(" {
          commentDepth = 1
        } else if ch == target {
          return i
        }
      }
      i = s.index(after: i)
    }
    return nil
  }
}
