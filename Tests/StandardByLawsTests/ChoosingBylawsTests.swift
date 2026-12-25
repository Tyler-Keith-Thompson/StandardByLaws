// The example under "Choose the bylaws" on the landing page (Sources/StandardByLaws/StandardByLaws.docc),
// verbatim but for its indentation, over this package's own sources.

import StandardByLaws
import Testing

extension Bylaw {
    fileprivate static let testsUseSwiftTesting = Bylaw(
        "tests-use-swift-testing",
        "Tests are written with Swift Testing"
    ) {
        Because("With one test library, there is one way to read, run and tag a test.")
        Precedent("AGENTS.md, Tests: Swift Testing, never XCTest")
        Passes("A file that imports Swift Testing") { "import Testing" }
        Fails("A file that imports XCTest") { "import XCTest // ← reported" }
        Fix("write the test with @Test and #expect")
        Check { codebase in
            Violations(matching: .named("XCTest"), in: try await codebase.imports)
        }
    }
}

@Suite("Choosing bylaws", .timeLimit(.minutes(1)))
struct ChoosingBylawsTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: try ([Bylaw].generic + [.testsUseSwiftTesting])
        .advisory(.noSharedSingletons)
        .rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
