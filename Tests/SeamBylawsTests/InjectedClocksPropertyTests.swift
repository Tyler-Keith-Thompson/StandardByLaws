// A property test against a naive reference: the statements known to take time from elsewhere are the
// ones reported, however they are mixed.

import PropertyBased
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Injected clocks: properties", .timeLimit(.minutes(1)))
struct InjectedClocksPropertyTests {
    @Test("Of any statements in a function, those that make their own time are reported", .tags(.randomized))
    func anyStatements() async {
        let reported = [
            "try await Task.sleep(for: limit)", "let clock = ContinuousClock()",
            "use(SuspendingClock.now)", "try await ContinuousClock().sleep(for: limit)",
        ]
        let leftAlone = [
            "try await clock.sleep(for: limit)", "poll(clock: ContinuousClock())",
            "try await Task.sleep(for: limit, clock: clock)", "var clock = SuspendingClock()",
            "ContinuousClock().measure {}",
        ]
        let statement = Gen.element(of: reported + leftAlone).map { $0! }
        await propertyCheck(count: 200, input: statement.array(of: 0 ... 12)) { statements in
            let source = (["func wait() async throws {"] + statements + ["}"]).joined(separator: "\n")
            let expected = statements.enumerated().filter { reported.contains($0.element) }.map { $0.offset + 2 }
            let codebase = Codebase(root: .sources(["Wait.swift": source]))
            let sut = Bylaw.injectedClocks.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual.sorted() == expected)
        }
    }
}
