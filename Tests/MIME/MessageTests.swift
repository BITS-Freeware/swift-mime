import Foundation
import XCTest
@testable import MIME

/// M0 fixture tests: every RFC example file in `Tests/Fixtures` parses to a
/// message that keeps its exact bytes. The fixture set and their RFC/section
/// provenance are named in `Tests/Fixtures/SOURCE.md`.
final class FixtureTests: XCTestCase {
    private static let fixtureDir = "Fixtures"

    /// All fixture files, by name (no extension).
    private static func fixtureNames() throws -> [String] {
        guard let dir = Bundle.module.url(forResource: fixtureDir, withExtension: nil) else {
            throw TestError.missingFixtures
        }
        let files = try FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: nil
        )
        return files
            .map { $0.deletingPathExtension().lastPathComponent }
            .filter { $0 != "SOURCE" }
            .sorted()
    }

    func testEveryFixtureParsesAndKeepsItsBytes() throws {
        let names = try Self.fixtureNames()
        XCTAssertFalse(names.isEmpty, "expected at least one fixture")
        for name in names {
            guard let url = Bundle.module.url(
                forResource: name, withExtension: "eml", subdirectory: Self.fixtureDir
            ) else {
                throw TestError.missingFixture(name)
            }
            let bytes = try Data(contentsOf: url)
            XCTAssertFalse(bytes.isEmpty, "fixture \(name) is empty")
            let message = try Message.parse([UInt8](bytes))
            XCTAssertEqual(message.raw, [UInt8](bytes), "fixture \(name) lost bytes")
        }
    }

    func testEmptyInputIsRejected() {
        XCTAssertThrowsError(try Message.parse([])) { error in
            XCTAssertEqual(error as? MIMEError, .empty)
        }
    }
}

private enum TestError: Error, Equatable {
    case missingFixtures
    case missingFixture(String)
}
