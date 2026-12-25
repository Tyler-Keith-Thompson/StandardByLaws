// Hand-worked cases for "State is one value, not a flag and an error that can disagree". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import StateBylaws
import Testing

@Suite("State in one value", .timeLimit(.minutes(1)))
struct StateInOneValueTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.stateInOneValue.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "state-in-one-value")
        #expect(sut.name == "State is one value, not a flag and an error that can disagree")
        #expect(sut.hint == "keep the state in an enum with a case for each state, such as loading, loaded and failed")
    }

    @Test("A stored loading flag beside a stored optional error is reported once, at the type", arguments: [
        "var isLoading: Bool; var error: (any Error)?",
        "var isLoading = false; var error: Error?",
        "var isFetching = false; var failure: NetworkError?",
        "var isRefreshing = false; var error: Network.LoadError?",
        "var isLoadingNextPage = false; var error: Optional<LoadError>",
        "var error: (any Error)?; var isLoading = false",
        "@Published private(set) var isLoading = false; @Published private(set) var error: (any Error)?",
        "var isLoading = false { didSet { log() } }; var error: (any Error)? { willSet { log() } }",
        "var isLoading = false; var isFetching = false; var error: LoadError?; var other: LoadError?",
    ])
    func reported(properties: String) async throws {
        for kind in ["struct", "final class", "actor"] {
            let codebase = Codebase(root: .sources(["Search.swift": "import Foundation\n\(kind) Search {\n\(properties)\n}"]))
            let sut = Bylaw.stateInOneValue.rule(for: codebase)

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [2], "\(kind)")
        }
    }

    @Test("Anything else is left alone", arguments: [
        "struct Search { var isLoading = false }",
        "struct Search { var error: (any Error)? }",
        "enum Search { case loading; case failed(any Error) }",
        "struct Search { var isLoading: Bool { true }; var error: (any Error)? }",
        "struct Search { var isLoading = false; var error: (any Error)? { nil } }",
        "struct Search { var isLoading: Bool { get { true } set {} }; var error: (any Error)? }",
        "struct Search { let isLoading: Bool; var error: (any Error)? }",
        "struct Search { var isLoading = false; let error: (any Error)? }",
        "struct Search { static var isLoading = false; var error: (any Error)? }",
        "struct Search { var isLoading = false; static var error: (any Error)? }",
        "struct Search { var isLoading = false; var error: any Error }",
        "struct Search { var isLoading = false; var result: String? }",
        "struct Search { var isEnabled = false; var error: (any Error)? }",
        "struct Search { var isLoading: Binding<Bool>; var error: (any Error)? }",
        "struct Search { var isLoading = false; struct Failure { var error: (any Error)? } }",
        "func search() { var isLoading = false; var error: (any Error)? }",
    ])
    func leftAlone(source: String) async throws {
        let codebase = Codebase(root: .sources(["Search.swift": source]))
        let sut = Bylaw.stateInOneValue.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any types, those with both a stored flag and a stored error are reported")
    func anyTypes() async {
        let flags = ["var isLoading = false", "var isFetching: Bool"]
        let errors = ["var error: (any Error)?", "var failure: LoadError?"]
        let others = ["let isLoading = false", "var error: (any Error)? { nil }", "var isLoading: Bool { true }", "var count = 0"]
        let property = Gen.element(of: flags + errors + others).map { $0! }
        await propertyCheck(count: 200, input: property.array(of: 0 ... 4).array(of: 0 ... 8)) { types in
            // One type to a line.
            let source = types.enumerated().map { "struct T\($0) { \($1.joined(separator: "; ")) }" }.joined(separator: "\n")
            let expected = types.enumerated().filter { _, properties in
                !Set(properties).isDisjoint(with: flags) && !Set(properties).isDisjoint(with: errors)
            }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Types.swift": source]))
            let sut = Bylaw.stateInOneValue.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
