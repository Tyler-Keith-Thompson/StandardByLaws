// Hand-worked cases for "A file holds one main type, and is named for it". Each test is self-contained:
// it writes its own sources inline and states its own expectations.

import ModuleBylaws
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("One main type per file", .timeLimit(.minutes(1)))
struct OneMainTypePerFileTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.oneMainTypePerFile.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "one-main-type-per-file")
        #expect(sut.name == "A file holds one main type, and is named for it")
        #expect(sut.hint == "give each type a file of its own, named for it")
    }

    @Test("Every main type but the one the file is named for is reported, at its line", arguments: [
        ("struct User {}\nstruct Account {}", [2]),
        ("struct Account {}\nstruct User {}", [1]),
        ("public struct User {}\npublic final class Account {}", [2]),
        ("struct User {}\nenum Role {}\nactor Session {}", [2, 3]),
        ("struct User {}\nprotocol Account {}", [2]),
        ("protocol User {}\nprotocol Member: User {}", [2]),
        ("protocol User {}\nstruct Guest: User {}\nstruct Account {}", [3]),
        ("struct Account {}\nstruct Session {}", [2]),
        ("struct Account {}\nstruct _User {}", [1]),
        ("struct User {}\nstruct NoUser: Error {}\nstruct NoRole: Error {}", [3]),
        ("struct User {}\nstruct Account {}\nfunc load() {}", [2]),
    ])
    func severalTypes(source: String, expected: [Int]) async throws {
        let codebase = Codebase(root: .sources(["Sources/App/User.swift": source]))
        let sut = Bylaw.oneMainTypePerFile.rule(for: codebase)

        let actual = try await sut.violations().offenders.map(\.location.line).sorted()

        #expect(actual == expected)
    }

    @Test("A file's only main type is reported when the file is named for something else", arguments: [
        "struct Account {}",
        "protocol Account {}",
        "struct Account { func close() {} }",
        "protocol Account {}\nstruct _Account: Account {}",
        "struct Account {}\nextension Account {}",
        "struct NoAccount: Error {}",
    ])
    func otherName(source: String) async throws {
        let codebase = Codebase(root: .sources(["Sources/App/User.swift": source]))
        let sut = Bylaw.oneMainTypePerFile.rule(for: codebase)

        let actual = try await sut.violations().offenders.map(\.location.line)

        #expect(actual == [1])
    }

    @Test("Anything else is left alone", arguments: [
        ("User.swift", "struct User {}"),
        ("User.swift", "struct User { struct Role {}; enum Kind {} }"),
        ("User.swift", "struct User {}\nprivate struct Record {}\nfileprivate enum Kind {}\nprivate protocol Row {}"),
        ("User.swift", "struct User {}\nextension User {}\nextension String {}"),
        ("User.swift", "struct User {}\nstruct NoUser: Error {}"),
        ("User.swift", "struct NoUser: Error {}\nstruct User {}"),
        ("User.swift", "protocol User {}\nstruct _User: User {}\nstruct Guest: User {}"),
        ("User.swift", "protocol User {}\nstruct Guest {}\nextension Guest: User {}"),
        ("User.swift", "protocol Member {}\nstruct User: Member {}"),
        ("User.swift", "struct _User {}"),
        ("User.swift", "#if os(iOS)\nstruct User {}\n#else\nstruct User {}\n#endif"),
        ("User.swift", "func load() { struct Row {} }"),
        ("user.swift", "struct User {}"),
        ("User.swift", "struct Account {}\nextension String {}"),
        ("User.swift", "struct Account {}\nfunc load() {}"),
        ("User+Search.swift", "extension User {}"),
        ("User+Search.swift", "struct Search {}"),
        ("main.swift", "struct Account {}"),
        ("UserTests.swift", "import Testing\nstruct Account {}\nstruct Session {}"),
        ("UserTests.swift", "import XCTest\nstruct Account {}\nstruct Session {}"),
        ("User.swift", ""),
    ])
    func leftAlone(file: String, source: String) async throws {
        let codebase = Codebase(root: .sources([file: source]))
        let sut = Bylaw.oneMainTypePerFile.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A file that extends a type of another file is named for the extension")
    func extensionOfAnotherFile() async throws {
        let codebase = Codebase(root: .sources([
            "Task.swift": "struct Task {}",
            "ToSequence.swift": "struct TaskSequence {}\nextension Task { func toSequence() -> TaskSequence { TaskSequence() } }",
        ]))
        let sut = Bylaw.oneMainTypePerFile.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any types in a file named for the first, the others that files can share are reported")
    func anyTypes() async {
        let access = Gen.element(of: ["", "private ", "public "]).map { $0! }
        let kind = Gen.element(of: ["struct", "enum", "protocol", "final class"]).map { $0! }
        await propertyCheck(count: 200, input: zip(access, kind).array(of: 0 ... 8)) { types in
            // One type to a line, after the file's own.
            let source = types.enumerated().map { index, type in
                let (access, kind) = type
                return "\(access)\(kind) T\(index) {}"
            }.joined(separator: "\n")
            let expected = types.enumerated().filter { $0.element.0 != "private " }.map { $0.offset + 2 }
            let codebase = Codebase(root: .sources(["User.swift": "struct User {}\n\(source)"]))
            let sut = Bylaw.oneMainTypePerFile.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line).sorted()

            #expect(actual == expected)
        }
    }
}
