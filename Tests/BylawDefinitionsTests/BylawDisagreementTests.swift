// A bylaw checked against its own examples. The bylaws here report every class named `Point`, and each
// test varies the examples around that.

import BylawDefinitions
import Foundation
import Generators
import Sampling
import StandardByLawsTestSupport
import Synchronization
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

    @Test("An example of several files is checked as a project, and its lines count from its own start")
    func severalFiles() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A package") {
                """
                // Package.swift
                // swift-tools-version: 6.2
                let package = Package(name: "Shapes", targets: [.target(name: "Shapes")])
                // Sources/Shapes/Point.swift
                struct Point {}
                """
            }
            Bylaw.Fails("A class in each of two files") {
                """
                // Sources/Shapes/Point.swift
                class Point {} // ← reported

                // Sources/Shapes/Nested/Point.swift

                class Point {} // ← reported
                """
            }
            Bylaw.Fails("The second file's class isn't marked") {
                """
                // Point.swift
                class Point {} // ← reported
                // Nested/Point.swift
                class Point {}
                """
            }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.map(\.example.title) == ["The second file's class isn't marked"])
        #expect(actual.map(\.reportedLines) == [[2, 4]])
    }

    @Test("A comment that only mentions a file, or comes after other code, starts no file", arguments: [
        "// See Point.swift\nclass Point {} // ← reported",
        "// Point.swift holds it\nclass Point {} // ← reported",
        "class Point {} // ← reported\n// Line.swift\nclass Line {}",
        "// Shapes.swift\nenum Shapes {\n// See Point.swift\nclass Point {} // ← reported\n}",
    ])
    func otherComments(code: String) async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { code }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = try await sut.disagreements()

        #expect(actual.isEmpty)
    }

    @Test("The check can read an example's Package.swift")
    func manifest() async throws {
        let sut = Bylaw("one-target", "A package has a target") {
            Bylaw.Because("An empty package builds nothing.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A target") { "// Package.swift\nlet package = Package(name: \"A\", targets: [.target(name: \"A\")])" }
            Bylaw.Fails("No target") { "// Package.swift\nlet package = Package(name: \"A\", targets: []) // ← reported" }
            Bylaw.Fix("add one")
            Bylaw.Check { codebase in
                let isEmpty = try await codebase.packageManifest.targets.knownValues.isEmpty
                let empty = Matcher<FunctionCall>("declare an empty package") { $0.name == "Package" && isEmpty }
                Violations(matching: empty, in: try await codebase.calls)
            }
        }

        let actual = try await sut.disagreements()

        #expect(actual.isEmpty)
    }

    @Test("A violation reported outside the example's files is on line 0")
    func reportedElsewhere() async throws {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { _ in
                let elsewhere = DeclarationLocation(filePath: "Elsewhere.swift", line: 1, column: 1)
                Violations(rule: "be here", offenders: [Offender(description: "it", location: elsewhere)], checkedCount: 1)
            }
        }

        let actual = try await sut.disagreements()

        #expect(actual.map(\.reportedLines) == [[0], [0]])
    }

    @Test("Checking the examples leaves none of their files behind")
    func filesRemoved() async throws {
        let paths = Mutex<[String]>([])
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in
                let files = try await codebase.files.map(\.path)
                let _ = paths.withLock { $0 += files }
                try await Violations(matching: .named("Point"), in: codebase.classes)
            }
        }

        _ = try await sut.disagreements()

        let actual = paths.withLock(\.self)
        #expect(actual.count == 2)
        #expect(actual.allSatisfy { !FileManager.default.fileExists(atPath: $0) })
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
