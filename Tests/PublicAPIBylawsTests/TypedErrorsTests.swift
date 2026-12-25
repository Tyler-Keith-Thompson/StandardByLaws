// Hand-worked cases for "A public function names the type of error it throws". Each test is
// self-contained: it writes its own sources inline and states its own expectations.

import PropertyBased
import PublicAPIBylaws
import StandardByLawsTestSupport
import Testing

@Suite("Typed errors", .timeLimit(.minutes(1)))
struct TypedErrorsTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.typedErrors.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "typed-errors")
        #expect(sut.name == "A public function names the type of error it throws")
        #expect(sut.hint == "declare the error's type, as in `throws(LoadError)`")
    }

    @Test("A public function or initializer with a bare throws is reported, at its line", arguments: [
        "public func load() throws {}",
        "public func load() async throws -> User { user }",
        "public func load(_ names: [String], from file: (String, Int)) throws -> [User] { [] }",
        "public func load(then use: (User) -> Void = { _ in }) throws {}",
        "public func load(with coder: DecoderRing) throws {}",
        "public func load<S: Store>(_ store: S) throws where S: Sendable {}",
        "public func load() throws -> (User) throws(LoadError) -> Void { use }",
        "@available(macOS 26, *) public func load() throws {}",
        "public struct Store { public init(path: String) throws {} }",
        "public struct Store { public static func load() throws {} }",
        "open class Store { open func load() throws {} }",
        "public protocol Store { func load() throws }",
        "public extension Store { func load() throws {} }",
        "public protocol Store {}; public struct Disk: Store, @unchecked Sendable, Hashable { public func load() throws {} }",
        "public class Store {}; public final class Disk: Store { public func load() throws {} }",
        "public protocol Store: AsyncMiddleware { func load() throws }",
        "public struct Library: AsyncMiddleware {}; public func load() throws {}",
    ])
    func reported(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Store.swift": "import Foundation\n\(declaration)"]))
        let sut = Bylaw.typedErrors.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("Anything else is left alone", arguments: [
        "public func load() {}",
        "public func load() throws(LoadError) {}",
        "public func load() async throws(LoadError) -> User { user }",
        "public func load(then use: Handler = { () throws in }) throws(LoadError) {}",
        "public func load() -> () throws -> User { read }",
        "public func load() { func read() throws {} }",
        "public func load(_ body: () throws -> Void) rethrows {}",
        "public func load(_ body: Body) rethrows -> () throws -> User { read }",
        "public func load(_ body: () throws -> Void) throws {}",
        "public func load(_ body: @escaping @Sendable () async throws -> Void) async throws {}",
        "func load() throws {}",
        "package func load() throws {}",
        "protocol Store { func load() throws }",
        "public protocol Store { func load() throws(LoadError) }",
        "public class Disk: Store { public override func load() throws {} }",
        "class Store {}; public class Disk: Store { public override func load() throws {} }",
        "public struct Store { init() throws {} }",
        "public struct Store { public init() {} }",
        "public struct Store { public init() throws(LoadError) {} }",
        "public struct Store { public init(_ body: () throws -> Void) throws {} }",
        "public struct Store { public init(from decoder: any Decoder) throws {} }",
        "public struct Store { public init(from decoder: Swift.Decoder) throws {} }",
        "public struct Store { public func encode(to encoder: any Encoder) throws {} }",
        "public struct URLMacro: ExpressionMacro { public static func expansion(of node: some Syntax) throws -> ExprSyntax { node } }",
        "public struct Disk: AsyncMiddleware { public func respond() throws {} }",
        "public protocol Store: AsyncMiddleware {}; extension Store { public func respond() throws {} }",
        "protocol Store: AsyncMiddleware {}; public struct Disk: Store { public func respond() throws {} }",
        "public struct Disk: Sendable, NIO.Handler { public init() throws {} }",
        "public struct Disk: Collector<Int> { public func respond() throws {} }",
        "public struct Disk {}; extension Disk: AsyncMiddleware { public func respond() throws {} }",
        "extension NIO.Channel: AsyncMiddleware { public func respond() throws {} }",
        "public enum Server { public struct Disk: AsyncMiddleware { public func respond() throws {} } }",
    ])
    func leftAlone(declaration: String) async throws {
        let codebase = Codebase(root: .sources(["Store.swift": declaration]))
        let sut = Bylaw.typedErrors.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any functions, the public ones with a bare throws and no throwing closure are reported")
    func anyFunctions() async {
        let access = Gen.element(of: ["", "package ", "public "]).map { $0! }
        let parameter = Gen.element(of: ["", "_ a: Int", "_ a: () -> Void", "_ a: () throws -> Void"]).map { $0! }
        let effects = Gen.element(of: ["", "async ", "throws ", "async throws ", "throws(LoadError) "]).map { $0! }
        await propertyCheck(count: 200, input: zip(access, parameter, effects).array(of: 0 ... 8)) { functions in
            // One function to a line.
            let source = functions.enumerated().map { index, function in
                let (access, parameter, effects) = function
                return "\(access)func f\(index)(\(parameter)) \(effects){}"
            }.joined(separator: "\n")
            let expected = functions.enumerated().filter { _, function in
                let (access, parameter, effects) = function
                return access == "public " && effects.hasSuffix("throws ") && !parameter.contains("throws")
            }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Functions.swift": source]))
            let sut = Bylaw.typedErrors.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
