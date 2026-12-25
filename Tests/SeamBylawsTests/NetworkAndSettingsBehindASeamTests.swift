// Hand-worked cases for "The network and stored settings are reached through a seam". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import PropertyBased
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Network and settings behind a seam", .timeLimit(.minutes(1)))
struct NetworkAndSettingsBehindASeamTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.networkAndSettingsBehindASeam.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "network-and-settings-behind-a-seam")
        #expect(sut.name == "The network and stored settings are reached through a seam")
        #expect(sut.hint == "take the `URLSession` or `UserDefaults` as a dependency, or use it only in a type behind a protocol")
    }

    @Test("A use in a body is reported once, at its line", arguments: ["URLSession.shared", "UserDefaults.standard"])
    func reported(service: String) async throws {
        let bodies = [
            "func load() {\nuse(\(service))\n}",
            "func load() {\n\(service).load()\n}",
            "func load() {\nlet service = \(service)\n}",
            "struct Client { func load() {\n\(service).load()\n} }",
            "struct Client: Sendable { func load() {\n\(service).load()\n} }",
            "struct Client { init() {\nself.service = \(service)\n} }",
            "struct Client { var service: Service {\n\(service)\n} }",
            "struct Client { var isOn = false { didSet {\n\(service).load()\n} } }",
            "extension Client { func load() {\n\(service).load()\n} }",
        ]
        for body in bodies {
            let sut = Bylaw.networkAndSettingsBehindASeam.rule(for: Codebase(root: .sources(["Client.swift": body])))

            let actual = try await sut.violations().offenders

            #expect(actual.map(\.location.line) == [2], "\(body)")
        }
    }

    @Test("A value a caller can replace, and any other service, are left alone", arguments: [
        "struct Client { var session = URLSession.shared }",
        "let session = URLSession.shared",
        "func load(session: URLSession = URLSession.shared) {}",
        "struct Client { init(session: URLSession = URLSession.shared) {} }",
        "let session = Factory { URLSession.shared }",
        "extension Container { var session: Factory<URLSession> { Factory { URLSession.shared } } }",
        "func load() { session.load() }",
        "func load() { NotificationCenter.default.post(note) }",
        "func load() { UserDefaults.group.load() }",
        "func load() { URLSession(configuration: .ephemeral).load() }",
        "protocol Client {}\nstruct _Client: Client { func load() { URLSession.shared.load() } }",
        "protocol Client {}\nstruct _Client: Client {}\nextension _Client { func load() { URLSession.shared.load() } }",
        "protocol Client {}\nextension Client { var session: URLSession { URLSession.shared } }",
    ])
    func leftAlone(source: String) async throws {
        let sut = Bylaw.networkAndSettingsBehindASeam.rule(for: Codebase(root: .sources(["Client.swift": source])))

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("A use in a file that imports a test library is left alone", arguments: ["Testing", "XCTest"])
    func inTheTests(library: String) async throws {
        let use = "func load() { URLSession.shared.load() }"
        let codebase = Codebase(root: .sources(["Client.swift": use, "ClientTests.swift": "import \(library)\n\(use)"]))
        let sut = Bylaw.networkAndSettingsBehindASeam.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.filePath) == ["/virtual/Client.swift"])
    }

    @Test("Of any statements, those that use a shared service are reported")
    func anyStatements() async {
        let uses = ["URLSession.shared.load()", "use(UserDefaults.standard)"]
        let others = ["session.load()", "use(defaults)", "FileManager.default.load()"]
        let statement = Gen.element(of: uses + others).map { $0! }
        await propertyCheck(count: 200, input: statement.array(of: 0 ... 12)) { statements in
            let expected = statements.enumerated().filter { uses.contains($0.element) }.map { $0.offset + 2 }
            let source = "func load() {\n\(statements.joined(separator: "\n"))\n}"
            let sut = Bylaw.networkAndSettingsBehindASeam.rule(for: Codebase(root: .sources(["Client.swift": source])))

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
