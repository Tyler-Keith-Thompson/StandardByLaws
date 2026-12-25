// Combining groups, leaving a bylaw out and making one advisory. Each test is self-contained: it defines
// the bylaws it needs inline.

import BylawDefinitions
import PropertyBased
import StandardByLawsTestSupport
import Synchronization
import Testing

@Suite("A group of bylaws", .timeLimit(.minutes(1)))
struct BylawGroupTests {
    @Test("Two groups that share a bylaw have one rule for each, in the order they first come in")
    func combined() {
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
        let sut = [bylaws[2], bylaws[0]] + [bylaws[0], bylaws[1], bylaws[2]]
        let expected: [Rule.ID] = ["third", "first", "second"]

        let actual = sut.rules(for: Codebase(root: .sources([:])))

        #expect(actual.map(\.id) == expected)
    }

    @Test("Leaving a bylaw out removes that one alone, and leaves the group it was called on unchanged")
    func without() throws {
        let sut = (["first", "second", "third"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }

        let actual = try sut.without(sut[1])

        #expect(actual.map(\.id) == ["first", "third"])
        #expect(sut.map(\.id) == ["first", "second", "third"])
    }

    @Test("Making a bylaw advisory changes that one alone, and leaves the group it was called on unchanged")
    func advisory() throws {
        let sut = (["first", "second", "third"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }

        let actual = try sut.advisory(sut[1])

        #expect(actual.map(\.id) == ["first", "second", "third"])
        #expect(actual.map(\.enforcement) == [.enforced, .advisory, .enforced])
        #expect(actual.rules(for: Codebase(root: .sources([:]))).map(\.enforcement) == [.enforced, .advisory, .enforced])
        #expect(sut.map(\.enforcement) == [.enforced, .enforced, .enforced])
    }

    @Test("A bylaw the group doesn't hold can't be left out or made advisory", arguments: [0, 1])
    func notInGroup(count: Int) {
        let bylaws = (["first", "second"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }
        let sut = Array(bylaws.prefix(count))

        #expect(throws: BylawNotInGroup()) { try sut.without(bylaws[1]) }
        #expect(throws: BylawNotInGroup()) { try sut.advisory(bylaws[1]) }
    }

    @Test("An advisory bylaw reports its violation as a warning, which doesn't fail the run")
    func advisoryReport() async throws {
        let bylaws = (["first"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }
        let codebase = Codebase(root: .sources(["Point.swift": "class Point {}"]))
        let sut = try #require(try bylaws.advisory(bylaws[0]).rules(for: codebase).first)
        let failures = Mutex<[Bool]>([])

        // Every issue the report records is matched here, so this test sees each and shows none.
        try await withKnownIssue {
            try await sut.report()
        } matching: { issue in
            failures.withLock { $0.append(issue.isFailure) }
            return true
        }

        let actual = failures.withLock(\.self)
        #expect(actual == [false])
    }

    @Test("Any steps leave the group a list edited one step at a time holds", .tags(.randomized))
    func agreesWithEditedList() async {
        let bylaws = (["0", "1", "2", "3"] as [Rule.ID]).map { id in
            Bylaw(id, "Points are values") {
                Bylaw.Because("Shared points move under their readers.")
                Bylaw.Precedent("AGENTS.md")
                Bylaw.Passes("A struct") { "struct Point {}" }
                Bylaw.Fails("A class") { "class Point {} // ← reported" }
                Bylaw.Fix("make it a struct")
                Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
            }
        }
        let steps = Gen.int(in: 0 ... 7).array(of: 0 ... 6)
        await propertyCheck(count: 200, input: Gen.int(in: 0 ... 3).array(of: 0 ... 8), steps) { start, steps in
            var ids = start
            var advisory: Set<Int> = []
            var sut = start.map { bylaws[$0] }
            for step in steps {
                // 0 to 3 leave that bylaw out; 4 to 7 make it advisory.
                let bylaw = step % 4
                let isHeld = ids.contains(bylaw)
                if step < 4 { ids.removeAll { $0 == bylaw } } else if isHeld { advisory.insert(bylaw) }
                let changed = step < 4 ? try? sut.without(bylaws[bylaw]) : try? sut.advisory(bylaws[bylaw])
                #expect((changed != nil) == isHeld)
                sut = changed ?? sut
            }
            var expected: [Int] = []
            for id in ids where !expected.contains(id) { expected.append(id) }

            let actual = sut.rules(for: Codebase(root: .sources([:])))

            #expect(actual.map(\.id.rawValue) == expected.map(String.init))
            #expect(actual.map { $0.enforcement == .advisory } == expected.map(advisory.contains))
        }
    }
}
