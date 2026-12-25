// The example under "Opt in to a library's bylaws" in the adoption article
// (Sources/StandardByLaws/StandardByLaws.docc/AdoptingStandardByLaws.md), verbatim but for its suite's
// name, which another test here has, over this package's own sources.

import DependencyInjectionBylaws
import StandardByLaws
import Testing

@Suite("Opting in")
struct OptingInTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: ([Bylaw].generic + [Bylaw].dependencyInjection).rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
