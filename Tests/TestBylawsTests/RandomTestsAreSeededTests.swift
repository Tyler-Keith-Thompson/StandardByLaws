// Hand-worked cases for "A test's random values come from a seed". Each test is self-contained: it writes
// its own sources inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import TestBylaws
import Testing

@Suite("Random tests are seeded", .timeLimit(.minutes(1)))
struct RandomTestsAreSeededTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.randomTestsAreSeeded.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "random-tests-are-seeded")
        #expect(sut.name == "A test's random values come from a seed")
        #expect(sut.hint == "draw from a generator made from a seed the test names, passed as `using:`")
    }

    @Test("A draw that names no generator is reported, at its line, in a file that imports a test library", arguments: [
        "let count = UInt.random(in: 2 ... 10)",
        "let count: Int = .random(in: 0 ..< 9)",
        "let bytes = (0 ..< 32).map { _ in UInt8.random(in: 0 ... 255) }",
        "let isReversed = Bool.random()",
        "let isReversed = Swift.Bool.random()",
        "let name = names.randomElement()",
        "let name = names.randomElement()!",
        "for name in names.shuffled() {}",
        "names.shuffle()",
        "struct Local { func draw() { names.shuffle() } }",
    ])
    func reported(statement: String) async throws {
        for library in ["Testing", "XCTest"] {
            let codebase = Codebase(root: .sources(["SearchTests.swift": "import \(library)\nfunc search() {\n\(statement)\n}"]))
            let sut = Bylaw.randomTestsAreSeeded.rule(for: codebase)

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [3], "\(library)")
        }
    }

    @Test("A draw from a generator, and any other call, are left alone", arguments: [
        "let count = Int.random(in: 0 ..< 9, using: &generator)",
        "let isReversed = Bool.random(using: &generator)",
        "let name = names.randomElement(using: &generator)",
        "let shuffled = names.shuffled(using: &generator)",
        "names.shuffle(using: &generator)",
        "let shuffled = generator.shuffled(names)",
        "generator.shuffle(&names)",
        "let order = Gen.shuffled(names)",
        "let key = APIKey.random()",
        "let key = MyBool.random()",
        "let token = [UInt8].random(count: 32)",
        "let count = generator.integer(in: 0 ..< 9)",
        "let value = random(in: 0 ..< 9)",
        "let sorted = names.sorted()",
    ])
    func leftAlone(statement: String) async throws {
        let codebase = Codebase(root: .sources(["SearchTests.swift": "import Testing\nfunc search() {\n\(statement)\n}"]))
        let sut = Bylaw.randomTestsAreSeeded.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("The same draw in a file that imports no test library is left alone")
    func outsideTheTests() async throws {
        let draw = "func roll() -> Int { Int.random(in: 1 ... 6) }"
        let codebase = Codebase(root: .sources(["Dice.swift": draw, "DiceTests.swift": "import Testing\n\(draw)"]))
        let sut = Bylaw.randomTestsAreSeeded.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/DiceTests.swift"])
    }

    @Test("Of any statements, those that draw without a generator are reported")
    func anyStatements() async {
        let draws = ["_ = Int.random(in: range)", "_ = Bool.random()", "_ = names.randomElement()", "_ = names.shuffled()"]
        let others = ["_ = Int.random(in: range, using: &generator)", "_ = names.shuffled(using: &generator)", "_ = Key.random()", "search()"]
        let statement = Gen.element(of: draws + others).map { $0! }
        await propertyCheck(count: 200, input: statement.array(of: 0 ... 12)) { statements in
            let expected = statements.enumerated().filter { draws.contains($0.element) }.map { $0.offset + 3 }
            let source = "import Testing\nfunc search() {\n\(statements.joined(separator: "\n"))\n}"
            let sut = Bylaw.randomTestsAreSeeded.rule(for: Codebase(root: .sources(["SearchTests.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
