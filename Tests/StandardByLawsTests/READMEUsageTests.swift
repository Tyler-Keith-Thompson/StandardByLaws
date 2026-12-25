// The README's usage example, verbatim below this comment, so the README cannot drift from the code.
// It checks this package's own sources, which Bazel stages (SOURCE_READING_TESTS in
// scripts/modules.py).

import StandardByLaws
import Testing

@Suite("Architecture")
struct ArchitectureTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: ([Bylaw].seams + [Bylaw].state + [Bylaw].publicAPI).rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
