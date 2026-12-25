public import BylawDefinitions

extension Bylaw {
    /// Reports a sleep in a test, unless it is on a clock the test was given or made to control.
    ///
    /// <doc:TestsDoNotSleep> shows what that covers.
    public static let testsDoNotSleep = Bylaw(
        "tests-do-not-sleep",
        "A test never waits in real time"
    ) {
        Because("A real wait makes every run slower, and the test still fails on a machine slower than the wait allows.")
        Precedent("ProjectTemplate, AGENTS.md: never sleep to let something happen; advance a `TestClock`")

        Passes("Sleeping on a clock the test controls") {
            """
            import Testing

            @Test func waits() async throws {
                let clock = TestClock()
                async let first: Void = clock.sleep(for: .seconds(1))
                async let second: Void = Task.sleep(for: .seconds(1), clock: clock)
                await clock.advance(by: .seconds(1))
                try await (first, second)
            }
            """
        }
        Passes("A sleep outside the tests") {
            "func retry() async throws { try await Task.sleep(for: .seconds(1)) }"
        }

        Fails("Waiting in real time") {
            """
            import Testing

            @Test func saves() async throws {
                try await Task.sleep(for: .seconds(1)) // ← reported
                try await ContinuousClock().sleep(for: .seconds(1)) // ← reported
                Thread.sleep(forTimeInterval: 1) // ← reported
                usleep(1_000) // ← reported
            }
            """
        }

        Misses("A real clock with a name of its own") {
            """
            import Testing

            @Test func saves() async throws {
                let clock = ContinuousClock()
                try await clock.sleep(for: .seconds(1))
            }
            """
        }

        Fix("advance a clock the test controls, such as a `TestClock`, or await a value the code under test sends")

        Check { codebase in
            let tests = Set(try await codebase.imports.filter(\.isOfATestLibrary).map(\.location.filePath))
            // `codebase.calls` leaves out the ones in a type declared inside a function.
            Violations(matching: .sleepInRealTime(in: tests), in: try await codebase.expressions)
        }
    }
}

extension Import {
    fileprivate var isOfATestLibrary: Bool { ["Testing", "XCTest"].contains(moduleName) }
}

extension Matcher<SourceExpression> {
    /// Matches sleeps in `files` that no test controls.
    fileprivate static func sleepInRealTime(in files: Set<String>) -> Matcher {
        Matcher("sleep in real time") { files.contains($0.location.filePath) && $0.sleepsInRealTime }
    }
}

extension SourceExpression {
    fileprivate var sleepsInRealTime: Bool {
        guard let function = calledExpression?.text else { return false }
        if function.wholeMatch(of: /Task(?:<.*>)?\.sleep/) != nil {
            guard let clock = arguments?.first(where: { $0.label == "clock" })?.expression.text else { return true }
            return clock.isRealClock
        }
        if function.hasSuffix(".sleep") { return String(function.dropLast(".sleep".count)).isRealClock }
        return ["sleep", "usleep", "nanosleep"].contains(function)
    }
}

extension String {
    /// Whether this is a thread, or a clock no test can move. SeamBylaws' `InjectedClocks` has a similar
    /// pattern: a line repeated costs less than one module of bylaws depending on another.
    fileprivate var isRealClock: Bool {
        wholeMatch(of: /Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/) != nil
    }
}
