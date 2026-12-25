// A bylaw checked against its own examples. The bylaws here report every class named `Point`, and each
// test varies the examples around that.

import BylawDefinitions
import Generators
import Sampling
import StandardByLawsTestSupport
import Testing

@Suite("Bylaw.Disagreement", .timeLimit(.minutes(1)))
struct BylawDisagreementTests {
    @Test("A bylaw whose examples show what its check does has no disagreements")
    func agreement() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("Classes on lines that touch, and one apart") {
                """
                class Point {} // ← reported
                class Point {} // ← reported

                class Point {} // ← reported
                """
            }
            Bylaw.Misses("A typealias") { "typealias Point = Box" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.isEmpty)
    }

    @Test("Each example the check disagrees with is returned, with the marked lines and the reported ones", arguments: [
        ("class Point {}\nclass Line {} // ← reported", [2], [1]),
        ("class Point {} // ← reported\nclass Point {}", [1], [1, 2]),
        ("class Point {} // ← reported\nclass Line {} // ← reported", [1, 2], [1]),
        ("struct Point {} // ← reported", [1], []),
        ("class Point {}", [], [1]),
    ] as [(String, [Int], [Int])])
    func failingExample(code: String, expectedLines: [Int], reportedLines: [Int]) async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fails("The other one") { code }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.map(\.example.title) == ["The other one"])
        #expect(actual.map(\.expectedLines) == [expectedLines])
        #expect(actual.map(\.reportedLines) == [reportedLines])
    }

    @Test("A passing example and a missed one disagree when the check reports them")
    func reportedPassingExample() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A class that passes") { "class Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Misses("A class that is missed") { "\nclass Point {}" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.map(\.example.title) == ["A class that passes", "A class that is missed"])
        #expect(actual.map(\.reportedLines) == [[1], [2]])
    }

    @Test("A marker in the wrong kind of example disagrees, even where the check reports just that line")
    func misplacedMarkers() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("Passes, but is marked") { "class Point {} // ← reported" }
            Bylaw.Fails("Fails, but isn't marked") { "struct Point {}" }
            Bylaw.Misses("Missed, but is marked") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.map(\.example.verdict) == [.passes, .fails, .misses])
        #expect(actual.map(\.expectedLines) == [[1], [], [1]])
        #expect(actual.map(\.reportedLines) == [[1], [], [1]])
    }

    @Test("A disagreement says which example it is and what is wrong with it")
    func descriptions() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A class") { "class Point {}" }
            Bylaw.Passes("A marked class") { "class Point {} // ← reported" }
            Bylaw.Fails("An unmarked class") { "class Point {}" }
            Bylaw.Fails("A struct") { "struct Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }
        let expected = [
            "\"A class\" marks lines [], but the check reports [1]",
            "\"A marked class\" isn't reported, so it must not mark lines [1]",
            "\"An unmarked class\" fails, so it must mark a line // ← reported",
            "\"A struct\" marks lines [1], but the check reports []",
        ]

        let actual = try await sut.disagreements().map(\.description)

        #expect(actual == expected)
    }

    @Test("Two violations on one line are one marked line")
    func sameLine() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("Two classes") { "class Point {}; class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.isEmpty)
    }

    @Test("An example that doesn't parse throws RuleError, even when the check never reads it")
    func syntaxError() async {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("Half a struct") { "struct {" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { _ in Violations<Offender>(rule: "be anything", offenders: [], checkedCount: 0) }
        }

        let actual = await #expect(throws: RuleError.self) { try await sut.disagreements() }

        #expect(actual?.rule == "points-are-values")
        guard case .codebase(.didNotParse) = actual?.cause else {
            Issue.record("Expected a syntax error, not \(String(describing: actual?.cause))")
            return
        }
    }

    @Test("A check that throws makes the examples throw RuleError")
    func throwingCheck() async {
        struct Broken: Error {}
        @Sendable func check() throws -> Violations<Offender> { throw Broken() }
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { _ in try check() }
        }

        let actual = await #expect(throws: RuleError.self) { try await sut.disagreements() }

        guard case let .other(error) = actual?.cause else {
            Issue.record("Expected the check's own error, not \(String(describing: actual?.cause))")
            return
        }
        #expect(error is Broken)
    }

    @Test("Of any lines, an example agrees exactly when its marked lines are the ones with a Point class", .tags(.randomized), arguments: [1, 2, 3, 4] as [UInt64])
    func anyLines(seed: UInt64) async throws {
        var generator = Xoshiro256StarStar(seed: seed)
        for _ in 0 ..< 25 {
            var lines: [String] = []
            var points: [Int] = []
            var marks: [Int] = []
            for line in 1 ... generator.integer(in: 1 ... 8) {
                let isPoint = generator.bernoulli(0.5)
                // Mostly right, so that whole examples often agree.
                let isMarked = generator.bernoulli(0.9) ? isPoint : !isPoint
                lines.append("class \(isPoint ? "Point" : "Line") {}\(isMarked ? " // ← reported" : "")")
                if isPoint { points.append(line) }
                if isMarked { marks.append(line) }
            }
            let code = lines.joined(separator: "\n")
            let sut = Bylaw("points-are-values", "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("Some classes") { code }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }

            let actual = try await sut.disagreements()

            #expect(actual.isEmpty == (points == marks && !marks.isEmpty), "seed \(seed): \(code)")
            #expect(actual.allSatisfy { $0.expectedLines == marks && $0.reportedLines == points }, "seed \(seed): \(code)")
        }
    }
}
