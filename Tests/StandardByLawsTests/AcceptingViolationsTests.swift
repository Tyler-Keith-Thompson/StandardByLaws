// What "Accept what is already there" in the adoption article says of a baseline
// (Sources/StandardByLaws/StandardByLaws.docc/AdoptingStandardByLaws.md), on a bylaw that reports a
// declaration and on one that reports an expression. The article's entry is the first one here, verbatim
// but for its indentation.

import StandardByLaws
import Testing

extension Baseline {
    fileprivate static let app = Baseline("app", entries: [
        Entry(rule: "no-shared-singletons", declaration: "shared", file: "Sources/App/Client.swift"),
        Entry(rule: "tests-do-not-sleep", declaration: "Task.sleep(nanoseconds: 1)", file: "Tests/AppTests/QueueTests.swift"),
    ])
}

@Suite("Accepting violations", .baseline(.app), .timeLimit(.minutes(1)))
struct AcceptingViolationsTests {
    @Test("A violation in the baseline doesn't fail the run", arguments: [Bylaw.noSharedSingletons, .testsDoNotSleep])
    func accepted(bylaw: Bylaw) async throws {
        let codebase = Codebase(root: .sources([
            "Sources/App/Client.swift": "final class Client { static let shared = Client() }",
            "Tests/AppTests/QueueTests.swift": "import Testing\n@Test func queue() async throws { try await Task.sleep(nanoseconds: 1) }",
        ]))

        try await bylaw.rule(for: codebase).report()
    }

    @Test("A new violation of the same bylaw still does", arguments: [
        (Bylaw.noSharedSingletons, "Store.swift"),
        (.testsDoNotSleep, "StoreTests.swift"),
    ])
    func new(bylaw: Bylaw, file: String) async throws {
        let codebase = Codebase(root: .sources([
            "Sources/App/Client.swift": "final class Client { static let shared = Client() }",
            "Sources/App/Store.swift": "final class Store { static let shared = Store() }",
            "Tests/AppTests/QueueTests.swift": "import Testing\n@Test func queue() async throws { try await Task.sleep(nanoseconds: 1) }",
            "Tests/AppTests/StoreTests.swift": "import Testing\n@Test func store() async throws { try await Task.sleep(nanoseconds: 1) }",
        ]))

        // An issue that doesn't match, such as one for the accepted violation, fails this test.
        try await withKnownIssue {
            try await bylaw.rule(for: codebase).report()
        } matching: { issue in
            issue.sourceLocation?.fileName == file
        }
    }
}
