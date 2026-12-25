public import BylawDefinitions

extension Bylaw {
    /// Reports a function that hands its result to a completion handler instead of being `async`.
    ///
    /// <doc:NoCompletionHandlers> shows what that covers.
    public static let noCompletionHandlers = Bylaw(
        "no-completion-handlers",
        "Asynchronous work returns its result"
    ) {
        Because("Nothing makes a function call its completion handler, and its caller can't compose or cancel the work.")
        Precedent("ProjectTemplate, AGENTS.md: async work is a pipeline of values")

        Passes("An `async` function") {
            "func load() async throws -> User { try await client.user() }"
        }
        Passes("A closure that isn't a completion") {
            "func onChange(_ action: @escaping (User) -> Void) {}"
        }
        Passes("A method of a type that conforms to a library's protocol, which may require it") {
            """
            struct Provider: TimelineProvider {
                func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {}
            }
            """
        }

        Fails("A completion handler") {
            """
            func load(completion: @escaping (Result<User, any Error>) -> Void) {} // ← reported
            func save(_ user: User, completionHandler: ((Bool) -> Void)?) {} // ← reported
            """
        }

        Misses("A completion handler by another name") {
            "func load(then finish: @escaping (User) -> Void) {}"
        }

        Fix("make the function `async` and return the result, or return a unit of work")

        Check { codebase in
            let handsOff: Matcher<Function> = .takeACompletionHandler(outside: try await codebase.typesALibraryShapes)
            // `codebase.functions` leaves out the ones protocols require.
            let required = try await codebase.protocols.flatMap(\.requiredFunctions)
            Violations(matching: handsOff, in: try await codebase.functions)
            Violations(rule: "return their result", offenders: required.filter { handsOff($0) }, checkedCount: required.count)
        }
    }
}

extension Matcher<Function> {
    /// Matches functions that take a completion handler, outside the types called `bound`.
    fileprivate static func takeACompletionHandler(outside bound: Set<String>) -> Matcher {
        Matcher("take a completion handler") { function in
            !function.isAsync
                && !function.isOverride
                && ["Void", "()"].contains(function.returnTypeName ?? "Void")
                && !bound.contains(function.enclosingTypeName?.unqualifiedTypeName ?? "")
                && function.parameters.contains(where: \.isACompletionHandler)
        }
    }
}

extension Parameter {
    /// Whether this is an escaping closure, which an optional one always is, named as a completion.
    fileprivate var isACompletionHandler: Bool {
        [label, name].contains { ["completion", "completionHandler"].contains($0) }
            && (typeName.contains("@escaping") || type.isOptional)
    }
}
