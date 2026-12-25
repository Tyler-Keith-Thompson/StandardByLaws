// Hand-worked cases for "Tests are written with Swift Testing". Each test is self-contained: it writes
// its own sources inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import TestBylaws
import Testing

@Suite("Tests use Swift Testing", .timeLimit(.minutes(1)))
struct TestsUseSwiftTestingTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.testsUseSwiftTesting.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "tests-use-swift-testing")
        #expect(sut.name == "Tests are written with Swift Testing")
        #expect(sut.hint == "write the test with @Test and #expect")
    }

    @Test("An import of XCTest is reported, at its line", arguments: [
        "import XCTest",
        "@preconcurrency import XCTest",
        "import class XCTest.XCTestCase",
        "import XCTest\nimport Testing",
        "import XCTest\nfinal class SumTests: XCTestCase { func testSum() { XCTAssertEqual(1 + 1, 2) } }",
    ])
    func reported(statement: String) async throws {
        let codebase = Codebase(root: .sources(["SearchTests.swift": "import Foundation\n\(statement)"]))
        let sut = Bylaw.testsUseSwiftTesting.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Any other file is left alone", arguments: [
        "import Testing",
        "import XCTestDynamicOverlay",
        "let library = \"import XCTest\"",
        "import XCTest\nfinal class LaunchTests: XCTestCase { func testLaunch() { XCUIApplication().launch() } }",
    ])
    func leftAlone(source: String) async throws {
        let codebase = Codebase(root: .sources(["SearchTests.swift": source]))
        let sut = Bylaw.testsUseSwiftTesting.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any files, those that import XCTest and don't drive the interface are reported")
    func anyFiles() async {
        let file = Gen.element(of: ["import XCTest", "import Testing", "import XCTest\nlet app = XCUIApplication()"]).map { $0! }
        await propertyCheck(count: 100, input: file.array(of: 0 ... 8)) { files in
            let sources = Dictionary(uniqueKeysWithValues: files.enumerated().map { ("File\($0.offset).swift", $0.element) })
            let expected = Set(sources.filter { $0.value == "import XCTest" }.map { "/virtual/\($0.key)" })
            let sut = Bylaw.testsUseSwiftTesting.rule(for: Codebase(root: .sources(sources)))

            let actual = Set(try await sut.violations().offenders.map(\.location.filePath))

            #expect(actual == expected)
        }
    }
}
