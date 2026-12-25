// The examples in the "Writing a bylaw" guide (Sources/BylawDefinitions/BylawDefinitions.docc), verbatim,
// so the guide can't drift from the code.

import BylawDefinitions
import Testing

extension Bylaw {
    static let asyncCodeUsesAfluent = Bylaw(
        "async-code-uses-afluent",
        "Asynchronous code is written with Afluent"
    ) {
        Because("With one way to write asynchronous work, there is one way to retry, cancel and test it.")
        Precedent("AGENTS.md, Seams and composition: async work is a pipeline of values")

        Passes("A file that imports Afluent") {
            "import Afluent"
        }
        Fails("A file that imports Combine") {
            "import Combine // ← reported"
        }

        Fix("write the work as a `DeferredTask`")

        Check { codebase in
            Violations(matching: .named("Combine"), in: try await codebase.imports)
        }
    }
}

@Suite("Writing a bylaw", .timeLimit(.minutes(1)))
struct GuideExampleTests {
    static let codebase = Codebase(root: .sources(["Sources/Search.swift": "import Afluent"]))

    @Test("The bylaw agrees with its examples")
    func examples() async throws {
        #expect(try await Bylaw.asyncCodeUsesAfluent.disagreements().isEmpty)
    }

    @Test("The sources follow the bylaws", arguments: [Bylaw.asyncCodeUsesAfluent].rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
