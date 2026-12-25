// Hand-worked cases for "Callers see a protocol, and not the type that implements it". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import PropertyBased
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Hidden implementations", .timeLimit(.minutes(1)))
struct HiddenImplementationsTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.hiddenImplementations.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "hidden-implementations")
        #expect(sut.name == "Callers see a protocol, and not the type that implements it")
        #expect(sut.hint == "make the type internal, and give callers the protocol")
    }

    @Test("A public type named after the protocol it implements is reported, at its line", arguments: [
        "public struct _SearchService: SearchService {}",
        "public struct SearchServiceImpl: SearchService {}",
        "public struct LiveSearchService: SearchService {}",
        "public final class _SearchService: SearchService {}",
        "open class _SearchService: SearchService {}",
        "public actor _SearchService: SearchService {}",
        "public enum _SearchService: SearchService {}",
        "public struct _SearchService: Sendable, SearchService {}",
        "public struct _SearchService {}; extension _SearchService: SearchService {}",
    ])
    func reported(type: String) async throws {
        let codebase = Codebase(root: .sources([
            "SearchService.swift": "public protocol SearchService {}",
            "Live.swift": "import Foundation\n\(type)",
        ]))
        let sut = Bylaw.hiddenImplementations.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/Live.swift"])
        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Any other type is left alone", arguments: [
        "struct _SearchService: SearchService {}",
        "package struct _SearchService: SearchService {}",
        "public struct _SearchService {}",
        "public struct _SearchService: Equatable {}",
        "public struct _Equatable: Equatable {}",
        "public struct SearchResult: Equatable {}",
        "public struct _Search: SearchService {}",
        "public struct SearchServiceImplementation: SearchService {}",
        "public struct DefaultSearchService: SearchService {}",
        "public struct InMemorySearchService: SearchService {}",
        "public struct Live: SearchService {}",
        "public struct Impl: SearchService {}",
        "public protocol _SearchService: SearchService {}",
    ])
    func leftAlone(type: String) async throws {
        let codebase = Codebase(root: .sources([
            "SearchService.swift": "public protocol SearchService {}",
            "Live.swift": type,
        ]))
        let sut = Bylaw.hiddenImplementations.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any types, the public ones that implement their namesake are reported", .tags(.randomized))
    func anyTypes() async {
        let access = Gen.element(of: ["", "package ", "public "]).map { $0! }
        let name = Gen.element(of: ["_NAME", "LiveNAME", "NAMEImpl", "DefaultNAME", "NAMEs"]).map { $0! }
        let conformance = Gen.element(of: ["NAME", "Other", "Equatable"]).map { $0! }
        await propertyCheck(count: 200, input: zip(access, name, conformance).array(of: 0 ... 10)) { types in
            // Each type has a protocol of its own, on the line before it.
            let source = types.enumerated().map { index, type in
                let (access, name, conformance) = type
                return "protocol NAME {}\n\(access)struct \(name): \(conformance) {}".replacing("NAME", with: "P\(index)x")
            }.joined(separator: "\n")
            let expected = types.enumerated().filter { _, type in
                let (access, name, conformance) = type
                return access == "public " && ["_NAME", "LiveNAME", "NAMEImpl"].contains(name) && conformance == "NAME"
            }.map { $0.offset * 2 + 2 }
            let codebase = Codebase(root: .sources(["Types.swift": source]))
            let sut = Bylaw.hiddenImplementations.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
