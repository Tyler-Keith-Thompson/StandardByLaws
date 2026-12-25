public import BylawDefinitions
import Foundation

extension Bylaw {
    /// Reports an assertion in a function that isn't a test.
    ///
    /// <doc:TestsMakeTheirOwnAssertions> shows what that covers.
    public static let testsMakeTheirOwnAssertions = Bylaw(
        "tests-make-their-own-assertions",
        "A test makes its own assertions"
    ) {
        Because("A test that asserts through a helper can't be read alone, and its failure points at the helper.")
        Precedent("ProjectTemplate, AGENTS.md: each test is self-contained, with no assertion helpers")

        Passes("An assertion in the test") {
            """
            @Test func sorts() {
                #expect([3, 1, 2].sorted() == [1, 2, 3])
            }
            """
        }
        Passes("A function nested in the test, for the body of a closure") {
            """
            @Test func sorts() {
                func body() { #expect([2, 1].sorted() == [1, 2]) }
                withContainer { body() }
            }
            """
        }
        Passes("A check written to be shared, whose failure points at the test that calls it") {
            """
            func checkSorts(_ sort: ([Int]) -> [Int], sourceLocation: SourceLocation = #_sourceLocation) {
                #expect(sort([2, 1]) == [1, 2], sourceLocation: sourceLocation)
            }
            """
        }

        Passes("A helper that unwraps the value it returns") {
            """
            func makeSettings() throws -> UserDefaults {
                try #require(UserDefaults(suiteName: "tests"))
            }
            """
        }
        Passes("A trait, whose checks run around each test") {
            """
            struct NoLeaks: TestTrait, TestScoping {
                func provideScope(for test: Test, testCase: Test.Case?, performing body: () async throws -> Void) async throws {
                    try await body()
                    #expect(liveObjects.isEmpty)
                }
            }
            """
        }

        Fails("An assertion in a helper") {
            """
            func expectSorted(_ values: [Int]) throws {
                let first = try #require(values.first) // ← reported
                #expect(values.min() == first) // ← reported
                if values.count > 9 { Issue.record("Too many values") } // ← reported
            }
            """
        }

        Misses("A helper that prepares a test") {
            """
            func makeStore() -> Store { Store(items: [1, 2, 3]) }
            """
        }

        Fix("make the assertion in the test, and let the helper return what it needs")

        Check { codebase in
            Violations(matching: .assertOutsideATest, in: try await codebase.syntaxNodes(of: .macroExpansion))
            Violations(matching: .assertOutsideATest, in: try await codebase.syntaxNodes(of: .functionCall))
        }
    }
}

extension Matcher<SourceNode> {
    /// Matches Swift Testing's assertions in functions that no test or trait holds.
    fileprivate static var assertOutsideATest: Matcher {
        Matcher("assert outside a test") { node in
            let functions = node.ancestors.filter { $0.kind == .functionDeclaration }
            guard node.isAnAssertion, let nearest = functions.first else { return false }
            return !functions.contains { $0.isATest || $0.isATraitsScope }
                && !(node.text.hasPrefix("#require") && nearest.returnsAValue)
        }
    }
}

extension SourceNode {
    /// Whether this is `#expect`, `#require` or `Issue.record`, without its caller's source location.
    fileprivate var isAnAssertion: Bool {
        text.prefixMatch(of: /#(?:expect|require)\b|Issue\.record\(/) != nil && !text.contains("sourceLocation: ")
    }

    fileprivate var isATest: Bool {
        children.contains { $0.kind == .attribute && $0.text.prefixMatch(of: /@(?:Testing\.)?Test\b/) != nil }
    }

    /// Whether this is the function that Swift Testing calls around each test a trait applies to.
    fileprivate var isATraitsScope: Bool { signature.contains("func provideScope(") }

    fileprivate var returnsAValue: Bool {
        // A parameter's own type may hold an arrow, so look after the last one.
        let parameters = children.last { $0.kind == .functionParameter }?.text ?? "("
        return signature.components(separatedBy: parameters).last?.contains("->") == true
    }

    /// The function's source without its body.
    private var signature: String {
        guard let body = children.last(where: { $0.kind == .codeBlock }) else { return text }
        return String(text.dropLast(body.text.count))
    }
}
