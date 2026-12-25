public import BylawDefinitions

extension Bylaw {
    /// Reports code that waits with `Task.sleep`, or that makes its own `ContinuousClock` or
    /// `SuspendingClock` to wait or tell the time with.
    ///
    /// <doc:InjectedClocks> shows what that covers. A new clock that is passed on, or that a caller can
    /// replace, is a dependency being supplied, so it passes.
    public static let injectedClocks = Bylaw(
        "injected-clocks",
        "Code that waits or tells the time takes its clock as a dependency"
    ) {
        Because("With a clock passed in, a test moves time forward itself instead of waiting for it.")
        Precedent("ProjectTemplate, AGENTS.md: time is a dependency")
        Precedent("Afluent: `delay` and `timeout` take a clock")

        Passes("Waiting on a clock that was passed in") {
            """
            struct Poller {
                let clock: any Clock<Duration>
                func wait() async throws { try await clock.sleep(for: .seconds(1)) }
                func pause() async throws { try await Task.sleep(for: .seconds(1), clock: clock) }
            }
            """
        }
        Passes("A default clock that a caller can replace") {
            """
            struct Timer { var clock: any Clock<Duration> = ContinuousClock() }
            func poll(clock: some Clock<Duration> = ContinuousClock()) {}
            """
        }
        Passes("A new clock passed on to the code that uses it") {
            "let pollerClock = Factory { AnyClock(ContinuousClock()) }"
        }
        Passes("Timing how long real work takes") {
            "let duration = ContinuousClock().measure { render() }"
        }

        Fails("Sleeping without a clock") {
            """
            func retry() async throws {
                try await Task.sleep(for: .seconds(1)) // ← reported
            }
            """
        }
        Fails("Making the clock where it is used") {
            """
            func poll() async throws {
                let clock = ContinuousClock() // ← reported
                let start = ContinuousClock.now // ← reported
                try await SuspendingClock().sleep(for: .seconds(1)) // ← reported
            }
            """
        }

        Misses("Time read another way") {
            """
            let start = Date()
            let uptime = DispatchTime.now()
            """
        }

        Fix("take a clock as a dependency, such as `any Clock<Duration>`, and wait or tell the time with it")

        Check { codebase in
            // `codebase.calls` leaves out the ones in a type declared inside a function.
            Violations(matching: .sleepsWithoutAnInjectedClock, in: try await codebase.expressions)
            Violations(matching: .keepsItsOwnClock, in: try await codebase.variableBindings)
            Violations(matching: .usesANewClock, in: try await codebase.expressions)
        }
    }
}

extension Matcher<SourceExpression> {
    /// Matches `Task.sleep`, unless it is given a clock from elsewhere.
    fileprivate static var sleepsWithoutAnInjectedClock: Matcher {
        Matcher("sleep without an injected clock") { expression in
            guard expression.calledExpression?.text.wholeMatch(of: /Task(?:<.*>)?\.sleep/) != nil else { return false }
            guard let clock = expression.arguments?.first(where: { $0.label == "clock" })?.expression.text else { return true }
            return clock.isNewClock || [".continuous", ".suspending"].contains(clock)
        }
    }
}

extension Matcher<VariableBinding> {
    /// Matches a constant that holds a new clock, which nothing outside can replace.
    fileprivate static var keepsItsOwnClock: Matcher {
        Matcher("keep its own clock") { !$0.isMutable && $0.initialValue?.text.isNewClock == true }
    }
}

extension Matcher<SourceExpression> {
    /// Matches a use of a clock made in place, such as `ContinuousClock.now`, but not `measure`: how long
    /// real work takes is only worth knowing from a real clock.
    fileprivate static var usesANewClock: Matcher {
        Matcher("use a clock made in place") {
            $0.text.wholeMatch(of: /(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.now)/) != nil
        }
    }
}

extension String {
    fileprivate var isNewClock: Bool { wholeMatch(of: /(?:Continuous|Suspending)Clock(?:\.init)?\(\)/) != nil }
}
