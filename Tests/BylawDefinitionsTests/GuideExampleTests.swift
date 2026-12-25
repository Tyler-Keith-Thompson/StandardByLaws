// The examples in the "Writing a bylaw" guide (Sources/BylawDefinitions/BylawDefinitions.docc), verbatim,
// so the guide can't drift from the code.

import BylawDefinitions
import Testing

extension Bylaw {
    static let testsUseSwiftTesting = Bylaw(
        "tests-use-swift-testing",
        "Tests are written with Swift Testing"
    ) {
        Because("With one test library, there is one way to read, run and tag a test.")
        Precedent("AGENTS.md, Tests: Swift Testing, never XCTest")

        Passes("A file that imports Swift Testing") {
            "import Testing"
        }
        Fails("A file that imports XCTest") {
            "import XCTest // ← reported"
        }

        Fix("write the test with @Test and #expect")

        Check { codebase in
            Violations(matching: .named("XCTest"), in: try await codebase.imports)
        }
    }
}

@Suite("Writing a bylaw", .timeLimit(.minutes(1)))
struct GuideExampleTests {
    static let codebase = Codebase(root: .sources(["Tests/PointTests.swift": "import Testing"]))

    @Test("The bylaw agrees with its examples")
    func examples() async throws {
        #expect(try await Bylaw.testsUseSwiftTesting.disagreements().isEmpty)
    }

    @Test("The tests follow the bylaws", arguments: [Bylaw.testsUseSwiftTesting].rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
