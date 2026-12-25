// Hand-worked cases for "A test never waits in real time". Each test is self-contained: it writes its
// own sources inline and states its own expectations.

import PropertyBased
import StandardByLawsTestSupport
import TestBylaws
import Testing

@Suite("Tests do not sleep", .timeLimit(.minutes(1)))
struct TestsDoNotSleepTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.testsDoNotSleep.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "tests-do-not-sleep")
        #expect(sut.name == "A test never waits in real time")
        #expect(sut.hint == "advance a clock the test controls, such as a `TestClock`, or await a value the code under test sends")
    }

    @Test("A sleep in real time is reported, at its line, in a file that imports a test library", arguments: [
        "try await Task.sleep(for: .seconds(1))",
        "try? await Task.sleep(nanoseconds: 1)",
        "try await Task<Never, Never>.sleep(for: .seconds(1))",
        "try await Task.sleep(for: .seconds(1), clock: .continuous)",
        "try await Task.sleep(for: .seconds(1), clock: .suspending)",
        "try await Task.sleep(for: .seconds(1), clock: ContinuousClock())",
        "try await ContinuousClock().sleep(for: .seconds(1))",
        "try await SuspendingClock.init().sleep(until: deadline)",
        "Thread.sleep(forTimeInterval: 0.2)",
        "sleep(1)",
        "usleep(1_000)",
        "nanosleep(&time, nil)",
        "final class Encoder { func encode() { usleep(1_000) } }",
    ])
    func reported(statement: String) async throws {
        for library in ["Testing", "XCTest"] {
            let codebase = Codebase(root: .sources(["SearchTests.swift": "import \(library)\nfunc search() async throws {\n\(statement)\n}"]))
            let sut = Bylaw.testsDoNotSleep.rule(for: codebase)

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [3], "\(library)")
        }
    }

    @Test("A sleep on a clock the test controls, and any other call, are left alone", arguments: [
        "try await clock.sleep(for: .seconds(1))",
        "try await testClock.sleep(until: deadline)",
        "try await Task.sleep(for: .seconds(1), clock: clock)",
        "await clock.advance(by: .seconds(1))",
        "let duration = ContinuousClock().measure { search() }",
        "await Task.yield()",
        "cat.sleep()",
    ])
    func leftAlone(statement: String) async throws {
        let codebase = Codebase(root: .sources(["SearchTests.swift": "import Testing\nfunc search() async throws {\n\(statement)\n}"]))
        let sut = Bylaw.testsDoNotSleep.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("The same sleep in a file that imports no test library is left alone")
    func outsideTheTests() async throws {
        let sleep = "func search() async throws { try await Task.sleep(for: .seconds(1)) }"
        let codebase = Codebase(root: .sources(["Search.swift": sleep, "SearchTests.swift": "import Testing\n\(sleep)"]))
        let sut = Bylaw.testsDoNotSleep.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/SearchTests.swift"])
    }

    @Test("Of any statements, those that sleep in real time are reported")
    func anyStatements() async {
        let sleeps = ["await Task.sleep(for: limit)", "Thread.sleep(forTimeInterval: 1)", "usleep(1)", "await ContinuousClock().sleep(for: limit)"]
        let others = ["await clock.sleep(for: limit)", "await Task.sleep(for: limit, clock: clock)", "await clock.advance(by: limit)", "search()"]
        let statement = Gen.element(of: sleeps + others).map { $0! }
        await propertyCheck(count: 200, input: statement.array(of: 0 ... 12)) { statements in
            let expected = statements.enumerated().filter { sleeps.contains($0.element) }.map { $0.offset + 3 }
            let source = "import Testing\nfunc search() async {\n\(statements.joined(separator: "\n"))\n}"
            let sut = Bylaw.testsDoNotSleep.rule(for: Codebase(root: .sources(["SearchTests.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
