// Property tests against a naive reference: a property is reported exactly when its type is a class or
// an actor, it is static, it is more than fileprivate, and it holds its own type. Each test is
// self-contained; see NoSharedSingletonsTests.swift.

import Generators
import PropertyBased
import Sampling
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("No shared singletons: properties", .timeLimit(.minutes(1)))
struct NoSharedSingletonsPropertyTests {
    @Test("Of any types in a file, the reachable shared instances are reported, in order", .tags(.randomized))
    func oneFile() async {
        let kind = Gen.element(of: ["class", "final class", "actor", "struct", "enum"]).map { $0! }
        let access = Gen.element(of: ["", "private ", "fileprivate ", "internal ", "package ", "public "]).map { $0! }
        let isStatic = Gen.bool()
        // TYPE stands for the declaring type's name; the first four hold an instance of it.
        let value = Gen.element(of: [
            "= TYPE()", "= TYPE.init()", ": TYPE = .init()", ": TYPE = make()",
            "= Other()", ": Other = .init()", "= [TYPE()]", ": TYPE { TYPE() }",
        ]).map { $0! }
        let declarations = zip(kind, access, isStatic, value).array(of: 0 ... 12)
        await propertyCheck(count: 200, input: declarations) { declarations in
            let source = declarations.enumerated().map { index, declaration in
                let (kind, access, isStatic, value) = declaration
                let property = "\(access)\(isStatic ? "static " : "")var value \(value)"
                return "\(kind) Type\(index) { \(property.replacing("TYPE", with: "Type\(index)")) }"
            }.joined(separator: "\n")
            let expected = declarations.enumerated().filter { _, declaration in
                let (kind, access, isStatic, value) = declaration
                return ["class", "final class", "actor"].contains(kind)
                    && !["private ", "fileprivate "].contains(access)
                    && isStatic
                    && ["= TYPE()", "= TYPE.init()", ": TYPE = .init()", ": TYPE = make()"].contains(value)
            }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Types.swift": source]))
            let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }

    @Test("Across many files, each shared instance is reported once, at its own file and line", .tags(.randomized), arguments: [1, 2, 3, 4] as [UInt64])
    func manyFiles(seed: UInt64) async throws {
        var generator = Xoshiro256StarStar(seed: seed)
        var sources: [String: String] = [:]
        var expected: Set<String> = []
        for file in 0 ..< 30 {
            let path = "Sources/Module\(file % 4)/File\(file).swift"
            var lines: [String] = []
            for line in 1 ... generator.integer(in: 1 ... 8) {
                let isReference = generator.bernoulli(0.5)
                let isShared = generator.bernoulli(0.5)
                let type = "Type\(file)x\(line)"
                lines.append("\(isReference ? "class" : "struct") \(type) { static let value = \(isShared ? type : "Other")() }")
                if isReference, isShared { expected.insert("/virtual/\(path):\(line)") }
            }
            sources[path] = lines.joined(separator: "\n")
        }
        let codebase = Codebase(root: .sources(sources))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders.map { "\($0.location.filePath):\($0.location.line)" }

        #expect(actual.count == expected.count, "seed \(seed)")
        #expect(Set(actual) == expected, "seed \(seed)")
    }
}
