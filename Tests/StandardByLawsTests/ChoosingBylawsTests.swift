// The example under "Choose the bylaws" in the adoption article
// (Sources/StandardByLaws/StandardByLaws.docc/AdoptingStandardByLaws.md), verbatim but for its
// indentation, over this package's own sources.

import StandardByLaws
import Testing

extension Bylaw {
    fileprivate static let asyncCodeUsesAfluent = Bylaw(
        "async-code-uses-afluent",
        "Asynchronous code is written with Afluent"
    ) {
        Because("With one way to write asynchronous work, there is one way to retry, cancel and test it.")
        Precedent("AGENTS.md, Seams and composition: async work is a pipeline of values")
        Passes("A file that imports Afluent") { "import Afluent" }
        Fails("A file that imports Combine") { "import Combine // ← reported" }
        Fix("write the work as a `DeferredTask`")
        Check { codebase in
            Violations(matching: .named("Combine"), in: try await codebase.imports)
        }
    }
}

@Suite("Choosing bylaws", .timeLimit(.minutes(1)))
struct ChoosingBylawsTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: try ([Bylaw].generic + [.asyncCodeUsesAfluent])
        .advisory(.noSharedSingletons)
        .rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
