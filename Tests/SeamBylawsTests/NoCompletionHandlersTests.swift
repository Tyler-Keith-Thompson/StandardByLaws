// Hand-worked cases for "Asynchronous work returns its result". Each test is self-contained: it writes
// its own sources inline and states its own expectations.

import PropertyBased
import SeamBylaws
import StandardByLawsTestSupport
import Testing

@Suite("No completion handlers", .timeLimit(.minutes(1)))
struct NoCompletionHandlersTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.noCompletionHandlers.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "no-completion-handlers")
        #expect(sut.name == "Asynchronous work returns its result")
        #expect(sut.hint == "make the function `async` and return the result, or return a unit of work")
    }

    @Test("A function that takes a completion handler is reported, at its line", arguments: [
        "func load(completion: @escaping (User) -> Void) {}",
        "func load(completionHandler: @escaping @Sendable (User) -> Void) {}",
        "func load(_ completion: @escaping () -> Void) {}",
        "func load(then completion: @escaping () -> Void) {}",
        "func load(completion finish: @escaping () -> Void) {}",
        "func load(completion: @escaping Handler) {}",
        "func load(completion: ((User) -> Void)?) {}",
        "func load(id: Int, completion: @escaping () -> Void) -> Void {}",
        "func load(completion: @escaping () -> Void) -> () {}",
        "func load(_ payload: Payload, completion: @escaping () -> Void) {}",
        "func session(session: URLSession, completion: @escaping () -> Void) {}",
        "struct Store: Sendable { func load(completion: @escaping () -> Void) {} }",
        "func save(_ session: URLSession, completion: @escaping () -> Void) {}",
        "public struct Store { static func load(completion: @escaping () -> Void) {} }",
        "protocol Store { func load(completion: @escaping () -> Void) }",
    ])
    func reported(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Store.swift": "import Foundation\n\(declaration)"]))
        let sut = Bylaw.noCompletionHandlers.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Anything else is left alone", arguments: [
        "func load() async throws -> User { user }",
        "func load() {}",
        "func load(completion: @escaping () -> Void) async {}",
        "func load(completion: @escaping () -> Void) -> Task<Void, Never> { task }",
        "func load(completion: () -> Void) {}",
        "func load(completion: Int) {}",
        "func map(_ transform: @escaping (User) -> Int) {}",
        "class Store {}; class Disk: Store { override func load(completion: @escaping () -> Void) {} }",
        "class Loader: NSObject, URLSessionTaskDelegate { func urlSession(_ session: URLSession, needNewBodyStream completionHandler: @escaping (InputStream?) -> Void) {} }",
        "class Loader: URLSessionTaskDelegate {\nfunc urlSession(\n_: URLSession,\ntask: URLSessionTask,\ncompletionHandler: @escaping () -> Void\n) {} }",
        "class Loader {}; extension Loader: UIApplicationDelegate { func application(_ application: UIApplication, completionHandler: @escaping () -> Void) {} }",
        "enum Widgets { struct Provider: TimelineProvider { func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {} } }",
        "protocol Session: PollerSession { func perform(completionHandler: @escaping () -> Void) }",
        "protocol Store { func load() async }",
    ])
    func leftAlone(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Store.swift": declaration]))
        let sut = Bylaw.noCompletionHandlers.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any functions, the ones that return nothing, aren't async and take a completion are reported")
    func anyFunctions() async {
        let parameter = Gen.element(of: ["", "id: Int", "completion: @escaping () -> Void", "transform: @escaping () -> Void"]).map { $0! }
        let effects = Gen.element(of: ["", "async "]).map { $0! }
        let result = Gen.element(of: ["", "-> Int "]).map { $0! }
        await propertyCheck(count: 200, input: zip(parameter, effects, result).array(of: 0 ... 8)) { functions in
            // One function to a line.
            let source = functions.enumerated().map { index, function in
                let (parameter, effects, result) = function
                return "func f\(index)(\(parameter)) \(effects)\(result){}"
            }.joined(separator: "\n")
            let expected = functions.enumerated().filter { _, function in
                let (parameter, effects, result) = function
                return parameter.hasPrefix("completion") && effects.isEmpty && result.isEmpty
            }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Functions.swift": source]))
            let sut = Bylaw.noCompletionHandlers.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
