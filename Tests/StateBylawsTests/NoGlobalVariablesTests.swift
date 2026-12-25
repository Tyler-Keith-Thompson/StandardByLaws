// Hand-worked cases for "No variable is global". Each test is self-contained: it writes its own sources
// inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import StateBylaws
import Testing

@Suite("No global variables", .timeLimit(.minutes(1)))
struct NoGlobalVariablesTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.noGlobalVariables.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "no-global-variables")
        #expect(sut.name == "No variable is global")
        #expect(sut.hint == "pass the value to the code that needs it, or make it a `@TaskLocal`")
    }

    @Test("A stored static variable that other files can change is reported, at its line", arguments: [
        "static var count = 0",
        "static var count: Int?",
        "static var count: Optional<Int>",
        "static var count: Int = 0",
        "public static var count = 0",
        "package static var count = 0",
        "nonisolated(unsafe) static var count = 0",
        "@MainActor static var count = 0",
        "weak static var owner: Owner?",
        "static var count = 0 { didSet { log() } }",
        "static var count = 0 { willSet { log() } }",
        "static var count = { 0 }()",
        "private(set) var other = 0; static var count = 0",
    ])
    func staticVariable(declaration: String) async throws {
        for kind in ["struct", "final class", "enum", "actor", "extension"] {
            let codebase = Codebase(root: .sources(["Search.swift": "import Foundation\n\(kind) Search {\n\(declaration)\n}"]))
            let sut = Bylaw.noGlobalVariables.rule(for: codebase)

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [3], "\(kind)")
        }
    }

    @Test("A stored top-level variable that other files can change is reported", arguments: [
        "var count = 0",
        "public var count = 0",
        "nonisolated(unsafe) var count: Int?",
        "@MainActor var count = 0 { didSet { log() } }",
    ])
    func topLevelVariable(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Search.swift": "import Foundation\n\(declaration)"]))
        let sut = Bylaw.noGlobalVariables.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Anything else is left alone", arguments: [
        "struct Search { static let count = 0 }",
        "struct Search { var count = 0 }",
        "struct Search { static var count: Int { 0 } }",
        "struct Search { static var count: Int { get { 0 } set {} } }",
        "struct Search { static var count: Int? { nil } }",
        "struct Search { @TaskLocal static var count = 0 }",
        "extension Tag { @Tag static var slow: Self }",
        "extension Container { @LazyRegister(scope: .cached) public static var search: SyncFactory<any Search> }",
        "protocol Search { static var count: Int { get } }",
        "struct Search { private static var count = 0 }",
        "struct Search { fileprivate static var count = 0 }",
        "struct Search { private(set) static var count = 0 }",
        "struct Search { static private(set) var count = 0 }",
        "struct Search { public fileprivate(set) static var count = 0 }",
        "struct Search { private(set) nonisolated(unsafe) static var count = 0 }",
        "struct Search { private(set) internal static var count = 0 }",
        "struct Search { private(set) package static var count = 0 }",
        "struct Search { private(set) public static var count = 0 }",
        "struct Search { private(set) weak static var owner: Owner? }",
        "private struct Search { static var count = 0 }",
        "fileprivate struct Search { static var count = 0 }",
        "private enum Outer { struct Search { static var count = 0 } }",
        "private struct Search {}\nextension Search { static var count = 0 }",
        "private extension Search { static var count = 0 }",
        "let count = 0",
        "private var count = 0",
        "fileprivate var count = 0",
        "private(set) var count = 0",
        "var count: Int { 0 }",
        "@TaskLocal var count = 0",
        "func search() { var count = 0 }",
    ])
    func leftAlone(source: String) async throws {
        let codebase = Codebase(root: .sources(["Search.swift": source]))
        let sut = Bylaw.noGlobalVariables.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A hidden type hides only its own variables", arguments: [
        ["Search.swift": "private struct Search {}\nstruct SearchModel { static var count = 0 }"],
        ["Search.swift": "private struct Search {}\nvar count = 0"],
        ["Search.swift": "struct Search { static var count = 0 }", "Other.swift": "private struct Search {}"],
    ])
    func otherHiddenTypes(sources: [String: String]) async throws {
        let sut = Bylaw.noGlobalVariables.rule(for: Codebase(root: .sources(sources)))

        let actual = try await sut.violations().offenders

        #expect(actual.count == 1)
        #expect(actual.first?.location.filePath == "/virtual/Search.swift")
    }

    @Test("Top-level variables of main.swift are the script's own, and its types' static ones aren't")
    func script() async throws {
        let source = "var failures = 0\nenum Settings { static var language = 0 }"
        let codebase = Codebase(root: .sources(["Tool/main.swift": source, "Tool/domain.swift": source]))
        let sut = Bylaw.noGlobalVariables.rule(for: codebase)

        let actual = try await sut.violations().offenders

        let lines = Dictionary(grouping: actual, by: \.location.filePath).mapValues { $0.map(\.location.line).sorted() }
        #expect(lines == ["/virtual/Tool/main.swift": [2], "/virtual/Tool/domain.swift": [1, 2]])
    }

    @Test("Of any members, the stored static variables other files can change are reported")
    func anyMembers() async {
        let globals = ["static var x: Int = 0", "public static var x: Int?", "@MainActor static var x = 0"]
        let others = ["static let x = 0", "var x = 0", "private static var x = 0", "private(set) static var x = 0", "static var x: Int { 0 }", "@TaskLocal static var x = 0"]
        let member = Gen.element(of: globals + others).map { $0! }
        await propertyCheck(count: 200, input: member.array(of: 0 ... 12)) { members in
            // One type to a line, so that the names don't clash.
            let source = members.enumerated().map { "struct T\($0) { \($1) }" }.joined(separator: "\n")
            let expected = members.enumerated().filter { globals.contains($0.element) }.map { $0.offset + 1 }
            let sut = Bylaw.noGlobalVariables.rule(for: Codebase(root: .sources(["Types.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
