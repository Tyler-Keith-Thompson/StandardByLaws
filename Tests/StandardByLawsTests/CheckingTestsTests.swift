// The example under "Check the tests" in the adoption article
// (Sources/StandardByLaws/StandardByLaws.docc/AdoptingStandardByLaws.md), verbatim but for its
// indentation. `swift test` runs it over this package's own tests; Bazel stages only the sources, so
// there it checks nothing.

import StandardByLaws
import Testing

@Suite("Tests")
struct CheckingTestsTests {
    static let tests = Codebase(root: .automatic(), including: ["Tests/**"])

    @Test("The tests follow the bylaws", arguments: [Bylaw].tests.rules(for: tests))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
