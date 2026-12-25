// What a definition says, and the rule it runs as. Each test is self-contained: it defines the bylaw it
// needs inline.

import BylawDefinitions
import Testing

@Suite("Bylaw", .timeLimit(.minutes(1)))
struct BylawTests {
    @Test("A definition holds what its clauses say, in order")
    func contents() {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Precedent("Afluent")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Passes("An enum") { "enum Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fails("An actor") { "actor Point {} // ← reported" }
            Bylaw.Misses("A typealias") { "typealias Point = Box" }
            Bylaw.Misses("An import") { "import Points" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        #expect(sut.id == "points-are-values")
        #expect(sut.requirement == "Points are values")
        #expect(sut.description == "Points are values")
        #expect(sut.reason == "Shared points move under their readers.")
        #expect(sut.precedents == ["AGENTS.md", "Afluent"])
        #expect(sut.examples.map(\.title) == ["A struct", "An enum", "A class", "An actor", "A typealias", "An import"])
        #expect(sut.examples.map(\.verdict) == [.passes, .passes, .fails, .fails, .misses, .misses])
        #expect(sut.examples.first?.code == "struct Point {}")
        #expect(sut.fix == "make it a struct")
    }

    @Test("Its rule carries the id, the requirement, the fix and the line of the definition")
    func rule() {
        let expectedLine = #line + 1
        let bylaw = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let sut = bylaw.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "points-are-values")
        #expect(sut.name == "Points are values")
        #expect(sut.hint == "make it a struct")
        #expect(sut.enforcement == .enforced)
        #expect(sut.location.fileName == "BylawTests.swift")
        #expect(sut.location.line == expectedLine)
        #expect(sut.location == bylaw.location)
    }

    @Test("Its rule reports what the check finds in the codebase")
    func violations() async throws {
        let bylaw = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }
        let codebase = Codebase(root: .sources(["Point.swift": "import Shapes\nclass Point {}\nclass Line {}"]))
        let sut = bylaw.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.name) == ["Point"])
        #expect(actual.map(\.location.line) == [2])
    }

    @Test("A group's rules come in the group's order, and an empty group has none")
    func rules() {
        let bylaws = (["first", "second", "third"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }
        let codebase = Codebase(root: .sources([:]))
        let expected: [Rule.ID] = ["first", "second", "third"]

        let actual = bylaws.rules(for: codebase)

        #expect(actual.map(\.id) == expected)
        #expect([Bylaw]().rules(for: codebase).isEmpty)
    }

    @Test("The blank parts of a definition are named, whatever whitespace they hold")
    func blankParts() {
        let sut = Bylaw(" ", "") {
            Bylaw.Because("\n\t")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Precedent("")
            Bylaw.Passes("") { "struct Point {}" }
            Bylaw.Fails("A class") { " \n" }
            Bylaw.Fix("")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }
        let expected = ["id", "requirement", "Because", "Fix", "Precedent", "title of a passes example", "code of \"A class\""]

        #expect(sut.blankParts == expected)
    }
}
