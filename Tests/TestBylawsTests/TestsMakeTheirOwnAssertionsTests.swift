// Hand-worked cases for "A test makes its own assertions". Each test is self-contained: it writes its own
// sources inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import TestBylaws
import Testing

@Suite("Tests make their own assertions", .timeLimit(.minutes(1)))
struct TestsMakeTheirOwnAssertionsTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "tests-make-their-own-assertions")
        #expect(sut.name == "A test makes its own assertions")
        #expect(sut.hint == "make the assertion in the test, and let the helper return what it needs")
    }

    @Test("An assertion in a function that isn't a test is reported once, at its line", arguments: [
        "#expect(isSorted)",
        "#expect(throws: Failure.self) { try sort() }",
        "let first = try #require(values.first)",
        "Issue.record(\"Not sorted\")",
        "Issue.record(error)",
        "values.forEach { #expect($0 > 0) }",
        "func nested() { #expect(isSorted) }",
    ])
    func reported(statement: String) async throws {
        for declaration in ["func check() throws", "private static func check() async throws", "@MainActor func check() throws", "@Testable func check() throws"] {
            let source = "struct SortTests { \(declaration) {\n\(statement)\n} }"
            let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources(["SortTests.swift": source])))

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [2], "\(declaration)")
        }
    }

    @Test("A helper that returns a value may unwrap it, and may judge nothing")
    func returningAValue() async throws {
        let signatures = [
            ("func make() throws -> Store", [4]),
            ("func make(count: Int, from source: (Int) -> Int = { $0 }) async throws -> Store", [4]),
            ("func make<S: Store>(_ store: S) throws -> S where S: Sendable", [4]),
            ("func make() throws", [3, 4]),
            ("func make(from source: (Int) -> Store) throws", [3, 4]),
        ]
        for (signature, expected) in signatures {
            let source = "import Testing\n\(signature) {\nlet store = try #require(stores.first)\n#expect(store.isEmpty)\n}"
            let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources(["StoreTests.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual.sorted() == expected, "\(signature)")
        }
    }

    @Test("An assertion in a test, or outside any function, is left alone", arguments: [
        "@Test func sorts() { #expect(isSorted) }",
        "@Test func sorts() { Issue.record(\"Not sorted\") }",
        "@Test(\"Sorts\", arguments: [1, 2]) @MainActor func sorts(count: Int) throws { try #require(isSorted) }",
        "@MainActor @Test func sorts() { #expect(isSorted) }",
        "@Testing.Test func sorts() { #expect(isSorted) }",
        "@Test func sorts() { func check() { #expect(isSorted) }; check() }",
        "@Test func sorts() { struct Probe { func check() { #expect(isSorted) } } }",
        "@Test func sorts() { values.forEach { #expect($0 > 0) } }",
        "struct NoLeaks: TestScoping { func provideScope(for test: Test, performing body: () -> Void) { #expect(isSorted) } }",
        "struct SortTests { init() throws { try #require(isSorted) } }",
        "let check = { #expect(isSorted) }",
    ])
    func inATest(source: String) async throws {
        let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources(["SortTests.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A helper that asserts nothing, or at its caller's source location, is left alone", arguments: [
        "sort(&values)",
        "#expect(isSorted, sourceLocation: sourceLocation)",
        "try #require(values.first, \"Empty\", sourceLocation: sourceLocation)",
        "Issue.record(\"Not sorted\", sourceLocation: sourceLocation)",
        "let url = #URL(\"https://example.com\")",
        "#expectation(isSorted)",
        "Issue.recording(isSorted)",
        "record(error)",
    ])
    func leftAlone(statement: String) async throws {
        let source = "func check() throws {\n\(statement)\n}"
        let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources(["SortTests.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any functions, those that assert and aren't tests are reported")
    func anyFunctions() async {
        let helpers = ["func f() { #expect(true) }", "func f() { Issue.record(error) }"]
        let others = ["@Test func f() { #expect(true) }", "func f() {}", "@Test func f() {}"]
        let function = Gen.element(of: helpers + others).map { $0! }
        await propertyCheck(count: 200, input: function.array(of: 0 ... 12)) { functions in
            // One type to a line, so that the names don't clash.
            let source = functions.enumerated().map { "struct T\($0) { \($1) }" }.joined(separator: "\n")
            let expected = functions.enumerated().filter { helpers.contains($0.element) }.map { $0.offset + 1 }
            let sut = Bylaw.testsMakeTheirOwnAssertions.rule(for: Codebase(root: .sources(["Tests.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual.sorted() == expected)
        }
    }
}
