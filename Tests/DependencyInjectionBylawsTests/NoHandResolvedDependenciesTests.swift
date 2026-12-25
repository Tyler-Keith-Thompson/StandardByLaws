// Hand-worked cases for "A type holds a dependency with an injection macro, never one it resolved by
// hand". Each test is self-contained: it writes its own sources inline and states its own expectations.

import DependencyInjectionBylaws
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("No hand-resolved dependencies", .timeLimit(.minutes(1)))
struct NoHandResolvedDependenciesTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.noHandResolvedDependencies.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "no-hand-resolved-dependencies")
        #expect(sut.name == "A type holds a dependency with an injection macro, never one it resolved by hand")
        #expect(sut.hint == "hold it with a macro, such as `@ConstructorInjected(Container.clock) var clock: AnyClock<Duration>`")
    }

    @Test("A stored property whose initial value is resolved by hand is reported, at its line, in any type", arguments: [
        "let clock = Container.clock()",
        "private static let clock: AnyClock<Duration> = Container.clock()",
        "@ObservedObject private var model = Container.model()",
        "lazy var client = Container.client(.gitHub)",
        "let database = try! Container.database()",
        "let clock = Container.clock() as any Clock<Duration>",
        "#if DEBUG\nlet clock = Container.clock()\n#endif",
    ])
    func storedProperty(member: String) async throws {
        let expected = member.hasPrefix("#if") ? [3] : [2]
        for type in ["struct Poller", "final class Poller", "actor Poller", "enum Poller", "extension Poller"] {
            let codebase = Codebase(root: .sources(["Poller.swift": "\(type) {\n\(member)\n}"]))
            let sut = Bylaw.noHandResolvedDependencies.rule(for: codebase)

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == expected, "\(type)")
        }
    }

    @Test("A property an initializer sets to one resolved by hand is reported, at its line", arguments: [
        "clock = Container.clock()",
        "self.clock = Container.clock()",
        "self.database = try await Container.database()",
        "if isLive { clock = Container.clock() }",
        "self.client = Container.client(configuration)",
    ])
    func assignment(statement: String) async throws {
        let source = "struct Poller {\ninit() async throws {\n\(statement)\n}\n}"
        let sut = Bylaw.noHandResolvedDependencies.rule(for: Codebase(root: .sources(["Poller.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [3])
    }

    @Test("A default argument resolved by hand is reported, at its line", arguments: [
        "init(clock: AnyClock<Duration> = Container.clock()) {}",
        "init(database: Database = try! Container.database()) {}",
        "func poll(clock: AnyClock<Duration> = Container.clock()) {}",
    ])
    func defaultArgument(member: String) async throws {
        let codebase = Codebase(root: .sources(["Poller.swift": "struct Poller {\n\(member)\n}"]))
        let sut = Bylaw.noHandResolvedDependencies.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("A property held with an injection macro is left alone", arguments: InjectionMacro.allCases)
    func heldWithAMacro(macro: InjectionMacro) async throws {
        let source = """
        struct Poller {
            @\(macro.rawValue)(Container.clock) var clock: AnyClock<Duration>
            @\(macro.rawValue)(Container.client, Container.session()) var client: any Client
        }
        """
        let sut = Bylaw.noHandResolvedDependencies.rule(for: Codebase(root: .sources(["Poller.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A dependency that is resolved but not kept, and any other value, are left alone", arguments: [
        "func poll() { let clock = Container.clock() }",
        "func poll() { last = Container.clock() }",
        "init() { let clock = Container.clock() }",
        "init() { _ = Container.clock() }",
        "init() { Container.clock().start() }",
        "init() { now = Container.clock().now }",
        "init() { makeClock = { Container.clock() } }",
        "init() { onStart { last = Container.clock() } }",
        "var clock: AnyClock<Duration> { Container.clock() }",
        "var now: Instant { let clock = Container.clock(); return clock.now }",
        "var now: Instant { get { let clock = Container.clock(); return clock.now } }",
        "let makeClock = { Container.clock() }",
        "let now = Container.clock().now",
        "let clock = Clocks.clock()",
        "let clock = Container.clock",
        "init(clock: AnyClock<Duration> = ContinuousClock()) { self.clock = clock }",
        "init(makeClock: () -> AnyClock<Duration> = { Container.clock() }) {}",
        "init(now: Instant = Container.clock().now) {}",
    ])
    func leftAlone(member: String) async throws {
        let codebase = Codebase(root: .sources(["Poller.swift": "struct Poller {\n\(member)\n}"]))
        let sut = Bylaw.noHandResolvedDependencies.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A constant outside any type is left alone")
    func topLevel() async throws {
        let codebase = Codebase(root: .sources(["main.swift": "let server = try Container.server()"]))
        let sut = Bylaw.noHandResolvedDependencies.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any members, those that keep a dependency resolved by hand are reported")
    func anyMembers() async {
        let kept = ["let a = Container.a()", "init(b: B = Container.b()) {}", "init() { c = Container.c() }"]
        let others = ["@Injected(Container.d) var d: D", "var e: E { Container.e() }", "func f() { let f = Container.f() }", "let g = G()"]
        let member = Gen.element(of: kept + others).map { $0! }
        await propertyCheck(count: 200, input: member.array(of: 0 ... 12)) { members in
            let expected = members.enumerated().filter { kept.contains($0.element) }.map { $0.offset + 2 }
            let source = "struct Poller {\n\(members.joined(separator: "\n"))\n}"
            let sut = Bylaw.noHandResolvedDependencies.rule(for: Codebase(root: .sources(["Poller.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
