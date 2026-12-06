import Foundation
import XCTest
@testable import MIME

/// M1 tests: header block and body split, folding/unfolding, every line-end
/// style, and the RFC 5322 section 2.2 and 4.5 rules.
final class HeaderTests: XCTestCase {
    private func bytes(_ s: String) -> [UInt8] { Array(s.utf8) }
    private func str(_ m: Message, _ r: Range<Int>) -> String {
        String(decoding: m.raw[r], as: UTF8.self)
    }

    // MARK: - Line-end styles (section 2.2)

    func testSplitCRLF() throws {
        let m = try Message.parse(bytes("From: a@example.com\r\nTo: b@example.com\r\n\r\nBody\r\n"))
        XCTAssertEqual(m.headers.count, 2)
        XCTAssertEqual(m.headers[0].name, "From")
        XCTAssertEqual(m.headers[1].name, "To")
        XCTAssertEqual(str(m, m.bodyRange), "Body\r\n")
    }

    func testSplitBareLF() throws {
        let m = try Message.parse(bytes("From: a@example.com\nTo: b@example.com\n\nBody\n"))
        XCTAssertEqual(m.headers.count, 2)
        XCTAssertEqual(m.headers[0].name, "From")
        XCTAssertEqual(m.headers[1].name, "To")
        XCTAssertEqual(str(m, m.bodyRange), "Body\n")
    }

    func testSplitMixedLineEnds() throws {
        let m = try Message.parse(bytes("From: a@example.com\r\nTo: b@example.com\n\nBody\n"))
        XCTAssertEqual(m.headers.count, 2)
        XCTAssertEqual(str(m, m.bodyRange), "Body\n")
    }

    // MARK: - Header/body split (section 2.2)

    func testNoBlankLineMeansNoBody() throws {
        let m = try Message.parse(bytes("From: a@example.com\r\nTo: b@example.com\r\n"))
        XCTAssertEqual(m.headers.count, 2)
        XCTAssertTrue(m.bodyRange.isEmpty)
    }

    func testBlankLineFirstMeansNoHeaders() throws {
        let m = try Message.parse(bytes("\r\nBody\r\n"))
        XCTAssertTrue(m.headers.isEmpty)
        XCTAssertEqual(str(m, m.bodyRange), "Body\r\n")
    }

    func testBodyIsEverythingAfterBlankLine() throws {
        let m = try Message.parse(bytes("From: a@example.com\r\n\r\nline one\r\nline two\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(str(m, m.bodyRange), "line one\r\nline two\r\n")
    }

    // MARK: - Folding and unfolding

    func testFoldedFieldIsOneField() throws {
        let m = try Message.parse(bytes("Subject: This is a long\r\n        subject line\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(m.headers[0].name, "Subject")
        XCTAssertEqual(m.headers[0].value, "This is a long subject line")
    }

    func testUnfoldMultipleFolds() throws {
        let m = try Message.parse(bytes("Subject: Hello\r\n        World\r\n        Again\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(m.headers[0].value, "Hello World Again")
    }

    func testEmptyFoldIsSkipped() throws {
        // An obsolete fold: a continuation line that is only WSP.
        let m = try Message.parse(bytes("Subject: Hello\r\n        \r\n        World\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(m.headers[0].value, "Hello World")
    }

    func testFieldWithNoValue() throws {
        let m = try Message.parse(bytes("Subject:\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(m.headers[0].name, "Subject")
        XCTAssertEqual(m.headers[0].value, "")
    }

    // MARK: - Byte ranges

    func testByteRangesRecoverOriginal() throws {
        let m = try Message.parse(bytes("Subject: Hello\r\nFrom: a@example.com\r\n\r\nBody\r\n"))
        XCTAssertEqual(str(m, m.headers[0].fieldRange), "Subject: Hello")
        XCTAssertEqual(str(m, m.headers[1].fieldRange), "From: a@example.com")
        XCTAssertEqual(str(m, m.headers[0].nameRange), "Subject")
        // The value range keeps the raw value, including the leading space.
        XCTAssertEqual(str(m, m.headers[0].valueRange), " Hello")
    }

    func testFoldedValueRangeKeepsFolding() throws {
        let m = try Message.parse(bytes("Subject: Hello\r\n        World\r\n\r\n"))
        // The raw value range spans both physical lines, folding included.
        XCTAssertEqual(str(m, m.headers[0].valueRange), " Hello\r\n        World")
        // The unfolded value is the convenience string.
        XCTAssertEqual(m.headers[0].value, "Hello World")
    }

    // MARK: - Obsolete syntax (section 4.5)

    func testObsoleteFoldWithTab() throws {
        let m = try Message.parse(bytes("Subject: Hello\r\n\tWorld\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 1)
        XCTAssertEqual(m.headers[0].value, "Hello World")
    }

    func testLineWithoutColonIsSkipped() throws {
        let m = try Message.parse(bytes("From: a@example.com\r\nNotAField\r\nTo: b@example.com\r\n\r\n"))
        XCTAssertEqual(m.headers.count, 2)
        XCTAssertEqual(m.headers[0].name, "From")
        XCTAssertEqual(m.headers[1].name, "To")
    }
}
