// Hand-worked cases for "A factory returns the protocol, not the type that implements it". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import DependencyInjectionBylaws
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("Factories return protocols", .timeLimit(.minutes(1)))
struct FactoriesReturnProtocolsTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.factoriesReturnProtocols.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "factories-return-protocols")
        #expect(sut.name == "A factory returns the protocol, not the type that implements it")
        #expect(sut.hint == "return it as the protocol, such as `Factory { _Search() as any Search }`")
    }

    @Test("A factory that returns an implementation as itself is reported, at its line", arguments: [
        "static let search = Factory { _SearchService() }",
        "public static let search = Factory(scope: .shared) { _SearchService() }",
        "static let search = Factory { _SearchService.init() }",
        "static let search = Factory { try _SearchService() }",
        "static let search = Factory { await _SearchService() }",
        "static let search = Factory { (session: Session) in _SearchService(session) }",
        "static let search = Factory { let limit: Int = 5; return _SearchService(limit) }",
        "static let search = Factory { _SearchService() /* as it is */ }",
        "static let store = Factory { DiskStore() }",
        "static let store = Factory { DiskStore.init() }",
        "static let store = Factory { DiskStore(onSave: { () -> Bool in true }) }",
        "static let cache = Factory { MemoryCache() }",
    ])
    func reported(member: String) async throws {
        let codebase = Codebase(root: .sources([
            "Container+Search.swift": "extension Container {\n\(member)\n}",
            "Store.swift": "protocol Store {}\nstruct DiskStore: Store {}\nfinal class MemoryCache {}\nextension MemoryCache: Store {}",
        ]))
        let sut = Bylaw.factoriesReturnProtocols.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("A factory that returns the protocol, or a type with none, is left alone", arguments: [
        "static let search = Factory { _SearchService() as SearchService }",
        "static let search = Factory { _SearchService() as any SearchService }",
        "static let search = Factory { (session: Session) in _SearchService(session)\nas any SearchService }",
        "static let search: SyncFactory<any SearchService> = Factory { _SearchService() }",
        "static let search = Factory { () -> any SearchService in _SearchService() }",
        "static let search = Factory(scope: .cached) { (session: Session) -> SearchService in\n_SearchService(session)\n}",
        "static let search = Factory<any SearchService> { _SearchService() }",
        "static let clock = Factory { AnyClock(ContinuousClock()) }",
        "static let cart = Factory { ShoppingCart() }",
        "static let search = Factory { fatalError() }",
        "static let search = Cache { _SearchService() }",
        "static let limit = 5",
    ])
    func leftAlone(member: String) async throws {
        let codebase = Codebase(root: .sources([
            "Container+Search.swift": "extension Container {\n\(member)\n}",
            "Cart.swift": "protocol Store {}\nstruct ShoppingCart: Sendable {}",
        ]))
        let sut = Bylaw.factoriesReturnProtocols.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Only a factory in an extension of Container is reported", arguments: [
        ("extension Container", true),
        ("public extension Container", true),
        ("extension DependencyInjection.Container", true),
        ("extension ContainerView", false),
        ("extension Services", false),
        ("enum Services", false),
    ])
    func place(declaration: String, isReported: Bool) async throws {
        let source = "\(declaration) {\nstatic let search = Factory { _SearchService() }\n}"
        let sut = Bylaw.factoriesReturnProtocols.rule(for: Codebase(root: .sources(["Services.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == (isReported ? [2] : []))
    }

    @Test("Of any factories, those that return an implementation as itself are reported")
    func anyFactories() async {
        let concrete = ["Factory { _Search() }", "Factory(scope: .cached) { DiskStore() }"]
        let others = ["Factory { _Search() as any Search }", "Factory { DiskStore() as any Store }", "Factory { Logger(label: \"\") }"]
        let factory = Gen.element(of: concrete + others).map { $0! }
        await propertyCheck(count: 200, input: factory.array(of: 0 ... 12)) { factories in
            let expected = factories.enumerated().filter { concrete.contains($0.element) }.map { $0.offset + 2 }
            let members = factories.enumerated().map { "static let factory\($0.offset) = \($0.element)" }
            let sources = [
                "Container.swift": "extension Container {\n\(members.joined(separator: "\n"))\n}",
                "Store.swift": "protocol Store {}\nstruct DiskStore: Store {}",
            ]
            let sut = Bylaw.factoriesReturnProtocols.rule(for: Codebase(root: .sources(sources)))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
