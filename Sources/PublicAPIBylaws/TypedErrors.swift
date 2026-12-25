public import BylawDefinitions

extension Bylaw {
    /// Reports a public function or initializer that throws without naming its error's type.
    ///
    /// <doc:TypedErrors> shows what that covers.
    public static let typedErrors = Bylaw(
        "typed-errors",
        "A public function names the type of error it throws"
    ) {
        Because("A bare `throws` doesn't tell a caller which errors to handle.")
        Precedent("ProjectTemplate, AGENTS.md: everything that can fail throws a typed error")
        Precedent("Grafluent, SwiftPRNG and ECS: public functions are declared `throws(SomeError)`")

        Passes("A typed error") {
            "public func load() throws(LoadError) -> User { throw .offline }"
        }
        Passes("A function that passes on what the caller's closure throws") {
            "public func withFile(_ body: (File) throws -> Void) throws { try body(file) }"
        }
        Passes("A signature that something else chose") {
            """
            extension User: Codable {
                public init(from decoder: any Decoder) throws {}
                public func encode(to encoder: any Encoder) throws {}
            }
            """
        }
        Passes("A method of a type that conforms to a library's protocol, which may require it") {
            """
            public struct Authenticate: AsyncMiddleware {
                public func respond(to request: Request) async throws -> Response { try await next(request) }
            }
            """
        }
        Passes("A function only its own package calls") {
            "func load() throws -> User { try read() }"
        }

        Fails("An untyped error") {
            """
            public struct Store {
                public init(path: String) throws {} // ← reported
                public func load() async throws -> User { try await read() } // ← reported
            }
            """
        }

        Misses("A property or subscript") {
            "extension Store { public var user: User { get throws { try read() } } }"
        }

        Fix("declare the error's type, as in `throws(LoadError)`")

        Check { codebase in
            let bound = try await codebase.typesALibraryShapes
            // `codebase.functions` leaves out the ones protocols require, whose errors the protocol chose.
            let untyped: Matcher<Function> = .throwAnUntypedError(outside: [])
            let required = try await codebase.protocols.flatMap(\.requiredFunctions)
            Violations(matching: .throwAnUntypedError(outside: bound), in: try await codebase.functions)
            Violations(matching: .throwAnUntypedError(outside: bound), in: try await codebase.initializers)
            Violations(rule: "type errors", offenders: required.filter { untyped($0) }, checkedCount: required.count)
        }
    }
}

extension Matcher<Function> {
    /// Matches public functions with a bare `throws` outside the types called `bound`.
    fileprivate static func throwAnUntypedError(outside bound: Set<String>) -> Matcher {
        Matcher("throw an untyped error") { function in
            function.visibility >= .public
                && function.isThrowing
                && !function.isOverride
                && !bound.contains(function.enclosingTypeName?.unqualifiedTypeName ?? "")
                && !function.parameters.leaveTheErrorOpen
                && function.hasABareThrows
        }
    }
}

extension Matcher<Initializer> {
    fileprivate static func throwAnUntypedError(outside bound: Set<String>) -> Matcher {
        Matcher("throw an untyped error") { initializer in
            initializer.visibility >= .public
                && initializer.isThrowing
                && !bound.contains(initializer.enclosingTypeName?.unqualifiedTypeName ?? "")
                && !initializer.parameters.leaveTheErrorOpen
                && initializer.hasABareThrows
        }
    }
}

extension [Parameter] {
    /// Whether the errors come from the caller: from its closure, or its encoder or decoder.
    fileprivate var leaveTheErrorOpen: Bool {
        contains { $0.typeName.contains(/\bthrows\b|(?:^|[ .])(?:Encoder|Decoder)$/) }
    }
}

extension SourceProviding {
    /// Whether the declaration's own effects hold `throws` without a type. `isThrowing` is also true of
    /// `rethrows` and of `throws(LoadError)`.
    fileprivate var hasABareThrows: Bool {
        var depth = 0
        for token in (try? tokens) ?? [] {
            switch token.text {
            case "(", "[": depth += 1
            case ")", "]": depth -= 1
            case "throws", "rethrows": if depth == 0 { return token.text == "throws" && token.next?.text != "(" }
            default: break
            }
        }
        return false
    }
}
