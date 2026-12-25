// Hand-worked cases for "Code that draws random values takes its generator as a dependency". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import PropertyBased
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Injected randomness", .timeLimit(.minutes(1)))
struct InjectedRandomnessTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let expectedHint = "draw with `using:` from a generator that was passed in, or from a `SystemRandomNumberGenerator` when no one may repeat the value"

        let sut = Bylaw.injectedRandomness.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "injected-randomness")
        #expect(sut.name == "Code that draws random values takes its generator as a dependency")
        #expect(sut.hint == expectedHint)
    }

    @Test("A draw in a body that names no generator is reported once, at its line", arguments: [
        "let damage = Int.random(in: 1 ... 6)",
        "let damage: Int = .random(in: 1 ... 6)",
        "let isCritical = Bool.random()",
        "let isCritical = Swift.Bool.random()",
        "let taunt = taunts.randomElement()!",
        "for enemy in enemies.shuffled() {}",
        "enemies.shuffle()",
        "let rolls = (0 ..< 3).map { _ in Int.random(in: 1 ... 6) }",
        "let damage = Int.random(in: 0 ... limit.max.value)",
        "let damage = Int.random(in: 1 ... .max)",
        "struct Local { func roll() -> Int { .random(in: 1 ... 6) } }",
    ])
    func reported(statement: String) async throws {
        let codebase = Codebase(root: .sources(["Attack.swift": "import Foundation\nfunc attack() {\n\(statement)\n}"]))
        let sut = Bylaw.injectedRandomness.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [3])
    }

    @Test("Every kind of body is one", arguments: [
        "struct Die { var roll: Int { .random(in: 1 ... 6) } }",
        "struct Die { var roll: Int { get { .random(in: 1 ... 6) } } }",
        "struct Die { let roll: Int; init() { roll = .random(in: 1 ... 6) } }",
        "extension Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "struct Die: Sendable { func roll() -> Int { .random(in: 1 ... 6) } }",
    ])
    func bodies(source: String) async throws {
        let sut = Bylaw.injectedRandomness.rule(for: Codebase(root: .sources(["Die.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.count == 1)
    }

    @Test("A draw from a named generator, a new seed, and any other call are left alone", arguments: [
        "let damage = Int.random(in: 1 ... 6, using: &generator)",
        "let isCritical = Bool.random(using: &generator)",
        "let taunt = taunts.randomElement(using: &generator)",
        "let order = enemies.shuffled(using: &generator)",
        "let order = generator.shuffled(enemies)",
        "let seed = UInt64.random(in: .min ... .max)",
        "let seed = UInt64.random(in: UInt64.min...UInt64.max)",
        "let seed = UInt64.random(in: 0 ... .max)",
        "let seed: UInt = .random(in: 0...(.max))",
        "let key = APIKey.random()",
        "let key = MyBool.random()",
        "let bytes = [UInt8].random(count: 32)",
        "let value = random(in: 1 ... 6)",
        "func roll(damage: Int = .random(in: 1 ... 6)) {}",
        "let die = Factory { Int.random(in: 1 ... 6) }",
    ])
    func leftAlone(statement: String) async throws {
        let codebase = Codebase(root: .sources(["Attack.swift": "func attack() {\n\(statement)\n}"]))
        let sut = Bylaw.injectedRandomness.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A property's first value is left alone", arguments: [
        "let salt = Int.random(in: 1 ... 6)",
        "enum Launch { static let salt = Int.random(in: 1 ... 6) }",
        "struct Die { var roll = Int.random(in: 1 ... 6) }",
        "struct Die { var roll: () -> Int = { Int.random(in: 1 ... 6) } }",
        "extension Container { static let die = Factory { Int.random(in: 1 ... 6) } }",
        "extension Container { var die: Factory<Int> { Factory { Int.random(in: 1 ... 6) } } }",
    ])
    func firstValues(source: String) async throws {
        let sut = Bylaw.injectedRandomness.rule(for: Codebase(root: .sources(["Die.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A protocol of the codebase, and a type that conforms to one, may draw", arguments: [
        "struct _Die: Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "final class _Die: Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "actor _Die: Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "enum _Die: Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "struct _Die: Die {}\nextension _Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "extension Die { func roll() -> Int { .random(in: 1 ... 6) } }",
        "enum Dice { struct _Die: Die {} }\nextension Dice._Die { func roll() -> Int { .random(in: 1 ... 6) } }",
    ])
    func behindAProtocol(source: String) async throws {
        let codebase = Codebase(root: .sources(["Die.swift": "protocol Die { func roll() -> Int }", "_Die.swift": source]))
        let sut = Bylaw.injectedRandomness.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A draw in a file that imports a test library is left alone", arguments: ["Testing", "XCTest"])
    func inTheTests(library: String) async throws {
        let draw = "func roll() -> Int { Int.random(in: 1 ... 6) }"
        let codebase = Codebase(root: .sources(["Dice.swift": draw, "DiceTests.swift": "import \(library)\n\(draw)"]))
        let sut = Bylaw.injectedRandomness.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/Dice.swift"])
    }

    @Test("Of any statements, those that draw without a generator are reported")
    func anyStatements() async {
        let draws = ["_ = Int.random(in: 1 ... 6)", "_ = Bool.random()", "_ = names.randomElement()", "_ = names.shuffled()"]
        let others = ["_ = Int.random(in: range, using: &generator)", "_ = UInt64.random(in: 0 ... .max)", "_ = Key.random()", "attack()"]
        let statement = Gen.element(of: draws + others).map { $0! }
        await propertyCheck(count: 200, input: statement.array(of: 0 ... 12)) { statements in
            let expected = statements.enumerated().filter { draws.contains($0.element) }.map { $0.offset + 2 }
            let source = "func attack() {\n\(statements.joined(separator: "\n"))\n}"
            let sut = Bylaw.injectedRandomness.rule(for: Codebase(root: .sources(["Attack.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
