public import BylawDefinitions

extension Bylaw {
    /// Reports an import of XCTest, except in a user interface test.
    ///
    /// <doc:TestsUseSwiftTesting> shows what that covers.
    public static let testsUseSwiftTesting = Bylaw(
        "tests-use-swift-testing",
        "Tests are written with Swift Testing"
    ) {
        Because("With one test library, there is one way to read, run and tag a test.")
        Precedent("ProjectTemplate, AGENTS.md: Swift Testing, never XCTest")

        Passes("A test written with Swift Testing") {
            """
            import Testing

            @Test func addition() { #expect(1 + 1 == 2) }
            """
        }
        Passes("A user interface test, which only XCTest can run") {
            """
            import XCTest

            final class LaunchTests: XCTestCase {
                func testLaunch() { XCUIApplication().launch() }
            }
            """
        }

        Fails("A test written with XCTest") {
            """
            import XCTest // ← reported

            final class AdditionTests: XCTestCase {
                func testAddition() { XCTAssertEqual(1 + 1, 2) }
            }
            """
        }

        Fix("write the test with @Test and #expect")

        Check { codebase in
            let interfaceTests = Set(try await codebase.calls.filter(\.drivesTheInterface).map(\.location.filePath))
            Violations(matching: .importXCTest(outside: interfaceTests), in: try await codebase.imports)
        }
    }
}

extension FunctionCall {
    fileprivate var drivesTheInterface: Bool { calledExpression == "XCUIApplication" }
}

extension Matcher<Import> {
    /// Matches imports of XCTest in files other than `files`.
    fileprivate static func importXCTest(outside files: Set<String>) -> Matcher {
        Matcher("import XCTest") { $0.moduleName == "XCTest" && !files.contains($0.location.filePath) }
    }
}
