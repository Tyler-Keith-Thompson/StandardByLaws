// Hand-worked cases for "Code that waits or tells the time takes its clock as a dependency". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import SeamBylaws
import Testing

@Suite("Injected clocks: hand-worked cases", .timeLimit(.minutes(1)))
struct InjectedClocksTests {
    @Test("The rule carries its id, its name and a hint to pass the clock in")
    func description() {
        let expectedHint = "take a clock as a dependency, such as `any Clock<Duration>`, and wait or tell the time with it"

        let sut = Bylaw.injectedClocks.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "injected-clocks")
        #expect(sut.name == "Code that waits or tells the time takes its clock as a dependency")
        #expect(sut.hint == expectedHint)
    }

    @Test("Time taken from anywhere but an injected clock is reported once, at its line", arguments: [
        "try await Task.sleep(for: .seconds(1))",
        "try? await Task.sleep(nanoseconds: 5)",
        "struct Retry { func wait() async throws { try await Task.sleep(for: .seconds(1)) } }",
        "try await Task<Never, Never>.sleep(for: limit)",
        "try await Task.sleep(until: deadline, clock: .continuous)",
        "try await Task.sleep(for: limit, clock: .suspending)",
        "try await Task.sleep(for: limit, clock: ContinuousClock())",
        "Task { try await Task.sleep(for: limit) }",
        "let clock = ContinuousClock()",
        "let clock = SuspendingClock()",
        "let clock = ContinuousClock.init()",
        "let clock: any Clock<Duration> = ContinuousClock()",
        "let now = ContinuousClock.now",
        "let now = SuspendingClock().now",
        "record(ContinuousClock.now)",
        "let instant = ContinuousClock().now.advanced(by: limit)",
        "try await ContinuousClock().sleep(for: limit)",
    ])
    func reported(statement: String) async throws {
        let source = "func wait() async throws {\n    \(statement)\n}"
        let codebase = Codebase(root: .sources(["Sources/App/Wait.swift": source]))
        let sut = Bylaw.injectedClocks.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/Sources/App/Wait.swift"])
        #expect(actual.map(\.location.line) == [2])
    }

    @Test("An injected clock, and a new one that is supplied to other code, are left alone", arguments: [
        "try await clock.sleep(for: .seconds(1))",
        "try await self.clock.sleep(until: deadline)",
        "try await Task.sleep(for: limit, clock: clock)",
        "let now = clock.now",
        "let duration = clock.measure { work() }",
        "let duration = ContinuousClock().measure { work() }",
        "try await SuspendingClock().measure { try await work() }",
        "var clock: any Clock<Duration> = ContinuousClock()",
        "delay(for: limit, clock: SuspendingClock())",
        "let clock = AnyClock(ContinuousClock())",
        "return ContinuousClock()",
        "let starts: [ContinuousClock.Instant] = []",
        "let clock = MyContinuousClock()",
        "try await MyTask.sleep(for: limit)",
        "Task.sleeper()",
        "Task { await work() }",
        "// Task.sleep(for: limit)",
        #"let text = "ContinuousClock.now""#,
    ])
    func leftAlone(statement: String) async throws {
        let source = "func wait() async throws {\n    \(statement)\n}"
        let codebase = Codebase(root: .sources(["Wait.swift": source]))
        let sut = Bylaw.injectedClocks.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A stored constant clock is reported, and a default argument isn't")
    func declarations() async throws {
        let source = """
        actor Poller {
            private let clock = ContinuousClock()
            init(clock: some Clock<Duration> = ContinuousClock()) {}
        }
        """
        let codebase = Codebase(root: .sources(["Poller.swift": source]))
        let sut = Bylaw.injectedClocks.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }
}
