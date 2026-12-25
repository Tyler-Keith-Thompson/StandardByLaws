// Hand-worked cases for "Dependencies are injected, not reached through a shared instance". Each test
// is self-contained: it writes its own sources inline and states its own expectations, so it can be
// copied into another file and still run. Inline sources sit under /virtual, swift-bylaws' root for
// them.

import SeamBylaws
import Testing

@Suite("No shared singletons: hand-worked cases", .timeLimit(.minutes(1)))
struct NoSharedSingletonsTests {
    @Test("The rule carries its id, its name and a hint with the fix, and fails a test")
    func description() throws {
        let codebase = Codebase(root: .sources([:]))
        let expectedHint = "take the value as a dependency, behind a protocol, instead of sharing an instance"

        let sut = try #require(seamBylaws(for: codebase).first)

        #expect(sut.id == "no-shared-singletons")
        #expect(sut.name == "Dependencies are injected, not reached through a shared instance")
        #expect(sut.hint == expectedHint)
        #expect(sut.enforcement == .enforced)
    }

    @Test("A shared instance is reported at its property, with its file and line")
    func location() async throws {
        let source = """
        final class Client {
            let name = "client"

            /// The one everybody uses.
            @MainActor
            static let shared = Client()
        }
        """
        let codebase = Codebase(root: .sources(["Sources/App/Client.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.name) == ["shared"])
        #expect(actual.map(\.location.filePath) == ["/virtual/Sources/App/Client.swift"])
        #expect(actual.map(\.location.line) == [6])
    }

    // `class` stored properties parse, though the compiler refuses them.
    @Test("A stored static property holding its own class is reported, however it is written", arguments: [
        "static let shared = Client()",
        "static var shared = Client()",
        "class var shared = Client()",
        "static let shared = Client.init()",
        "static let shared = Self()",
        "static let shared = Self.init()",
        "static let shared: Client = .init()",
        "static let shared: Client = makeClient()",
        "static let shared: Self = make()",
        "static let shared: any Fetching = Client()",
        "static var shared: Client?",
        "static var shared: Client!",
        "static var shared: Client? = nil",
        "static let shared = Client<Int>()",
        "static let shared: Client<Int> = .init()",
        "static let shared = Client { print($0) }",
        "static let shared = Client(session: Session(), retries: 3)",
        "static let shared = try! Client()",
        "static let shared = try? await Client()",
        "static let live = Client()",
        "static let `default` = Client()",
        "static var shared = Client() { didSet { print(shared) } }",
        "static var shared: Client? { didSet { print(1) } }",
        "static var shared: Client? { willSet { print(1) } }",
        "static let shared = Client(retries: 3)!",
        "static let shared = unsafe Client()",
        "public static let shared = Client()",
        "package static let shared = Client()",
        "internal static let shared = Client()",
        "public private(set) static var shared = Client()",
        "nonisolated(unsafe) static var shared = Client()",
    ])
    func reported(property: String) async throws {
        let codebase = Codebase(root: .sources(["Client.swift": "class Client {\n    \(property)\n}"]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("A property that isn't a reachable, stored, static instance of its class is left alone", arguments: [
        "private static let shared = Client()",
        "fileprivate static let shared = Client()",
        "static var shared: Client { Client() }",
        "static var shared: Client { get { Client() } }",
        "class var shared: Client { Client() }",
        "let next = Client()",
        "var next: Client?",
        "lazy var next = Client()",
        "static let logger = Logger(label: \"client\")",
        "static let lock = NSLock()",
        "static let factory = Factory { Client() }",
        "static let cost = measure(Client())",
        "static let name = Client().name",
        "static let all = [Client()]",
        "static let all: [Client] = []",
        "static let make: () -> Client = { Client() }",
        "static let other = Other.Client()",
        "static let other: Other.Client = .init()",
        "static let count = 1",
    ])
    func leftAlone(property: String) async throws {
        let codebase = Codebase(root: .sources(["Client.swift": "class Client {\n    \(property)\n}"]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Without an annotation or a call to the type's initializer, the type is unknown and left alone", arguments: [
        "static let shared = makeClient()",
        "static let shared = Client.make()",
        "static let shared = { Client() }()",
        "static let shared = App.Client()",
    ])
    func unknownType(property: String) async throws {
        let codebase = Codebase(root: .sources(["Client.swift": "class Client {\n    \(property)\n}"]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Classes and actors are reported; structs and enums are values, and left alone")
    func kinds() async throws {
        let source = """
        class Client { static let shared = Client() }
        actor Store { static let shared = Store() }
        struct Point { static let zero = Point() }
        enum Level { static let standard: Level = .init() }
        """
        let codebase = Codebase(root: .sources(["Kinds.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [1, 2])
    }

    @Test("A public class with no shared instance is left alone")
    func publicClass() async throws {
        let source = """
        public final class Session {
            public static let timeout = 30
            public let client: Client
            public init(client: Client) { self.client = client }
        }
        open class Base {}
        """
        let codebase = Codebase(root: .sources(["Session.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A global actor is left alone, as the language requires its shared instance")
    func globalActor() async throws {
        let source = """
        @globalActor
        actor Work { static let shared = Work() }
        @globalActor
        final class Drawing { static let shared = Drawing() }
        @MainActor
        final class Client { static let shared = Client() }
        """
        let codebase = Codebase(root: .sources(["Work.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [6])
    }

    @Test("A task-local instance is left alone, as a test can replace it for a scope")
    func taskLocal() async throws {
        let source = """
        final class Client {
            @TaskLocal static var current = Client()
            static let shared = Client()
        }
        """
        let codebase = Codebase(root: .sources(["Client.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [3])
    }

    @Test("A shared instance of a private or fileprivate type is left alone, as no other file can reach it")
    func privateType() async throws {
        let source = """
        private final class Client { static let shared = Client() }
        fileprivate actor Store { static let shared = Store() }
        """
        let codebase = Codebase(root: .sources(["Client.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A shared instance in an extension is reported in the type's file and in another, unless the extension is private")
    func extensions() async throws {
        let codebase = Codebase(root: .sources([
            "Client.swift": "class Client {}\nextension Client { static let shared = Client() }",
            "Client+Live.swift": "extension Client {\n    static let live: Client = .init()\n}",
            "Client+Private.swift": "private extension Client { static let hidden = Client() }",
            "Point.swift": "struct Point {}\nextension Point { static let zero = Point() }",
        ]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })
        let expected: Set = ["shared /virtual/Client.swift:2", "live /virtual/Client+Live.swift:2"]

        let offenders = try await sut.violations().offenders
        let actual = offenders.map { "\($0.name ?? "") \($0.location.filePath):\($0.location.line)" }

        #expect(actual.count == 2)
        #expect(Set(actual) == expected)
    }

    @Test("An extension of a type the codebase doesn't declare is left alone")
    func undeclaredType() async throws {
        let source = "extension URLSession { static let api = URLSession(configuration: .default) }"
        let codebase = Codebase(root: .sources(["Session.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A nested class is matched by its own name or its qualified one")
    func nested() async throws {
        let source = """
        enum Shop {
            class Client {
                static let shared = Client()
                static let live = Shop.Client()
                static let other = Stock.Client()
            }
        }
        extension Shop.Client { static let extended = Shop.Client() }
        """
        let codebase = Codebase(root: .sources(["Shop.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.name) == ["shared", "live", "extended"])
    }

    @Test("Of two types with one name, the one in the property's file decides, and elsewhere both must be references")
    func sameName() async throws {
        let codebase = Codebase(root: .sources([
            "A/Token.swift": "class Token { static let shared = Token() }",
            "B/Token.swift": "struct Token { static let empty = Token() }",
            "B/Token+Extra.swift": "extension Token { static let extra = Token() }",
        ]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/A/Token.swift"])
    }

    @Test("A private type of the same name in an unrelated file doesn't hide a shared instance", arguments: [
        "private struct Client {}",
        "fileprivate final class Client {}",
    ])
    func privateNamesake(other: String) async throws {
        let codebase = Codebase(root: .sources([
            "A/Client.swift": "public final class Client {}",
            "A/Client+Live.swift": "extension Client { static let live = Client() }",
            "B/Other.swift": other,
        ]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/A/Client+Live.swift"])
    }

    @Test("Each property of one declaration is judged by its own value")
    func severalBindings() async throws {
        let source = "class Client { static let shared = Client(), count = 1, live = Client() }"
        let codebase = Codebase(root: .sources(["Client.swift": source]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.name) == ["shared", "live"])
    }

    @Test("A codebase with no files, or an empty one, has no violations and no warnings", arguments: [
        [:], ["Empty.swift": ""],
    ])
    func empty(sources: [String: String]) async throws {
        let codebase = Codebase(root: .sources(sources))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = try await sut.findings()

        #expect(actual.violations.isEmpty)
        #expect(actual.warnings.isEmpty)
    }

    @Test("A source that doesn't parse throws RuleError, naming the rule and the file")
    func syntaxError() async throws {
        let codebase = Codebase(root: .sources(["Sources/Client.swift": "class {"]))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = await #expect(throws: RuleError.self) { try await sut.violations() }

        #expect(actual?.rule == "no-shared-singletons")
        #expect(actual?.description.contains("/virtual/Sources/Client.swift:1") == true)
        guard case .codebase(.didNotParse) = actual?.cause else {
            Issue.record("Expected a syntax error, not \(String(describing: actual?.cause))")
            return
        }
    }

    @Test("A root that isn't a directory throws RuleError")
    func missingRoot() async throws {
        let codebase = Codebase(root: .directory("/no/such/directory"))
        let sut = try #require(seamBylaws(for: codebase).first { $0.id == "no-shared-singletons" })

        let actual = await #expect(throws: RuleError.self) { try await sut.violations() }

        guard case .codebase(.notADirectory) = actual?.cause else {
            Issue.record("Expected a missing root, not \(String(describing: actual?.cause))")
            return
        }
    }
}
