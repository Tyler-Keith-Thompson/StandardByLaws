public import BylawDefinitions

extension Bylaw {
    /// Reports a factory resolved by hand, `Container.clock()`, where a type keeps the result.
    ///
    /// <doc:NoHandResolvedDependencies> shows what that covers. A value kept in a function's local, or
    /// resolved each time by a computed property, isn't held, so it passes.
    public static let noHandResolvedDependencies = Bylaw(
        "no-hand-resolved-dependencies",
        "A type holds a dependency with an injection macro, never one it resolved by hand"
    ) {
        Because("The macro says what a type depends on and when it resolves, in the one place a reader looks.")
        Precedent("DependencyInjection: `@Injected`, `@LazyInjected` and `@ConstructorInjected`")

        Passes("Dependencies held with the macros") {
            """
            struct Poller {
                @ConstructorInjected(Container.clock) private var clock: AnyClock<Duration>
                @Injected(Container.client, Self.configuration) private var client: any Client
                private static var configuration: Configuration { Container.configuration() }
            }
            """
        }
        Passes("A dependency used where it is resolved") {
            """
            func start() async throws {
                let server = try Container.server()
                try await server.run()
            }
            """
        }

        Fails("Storing what a factory returned") {
            """
            final class Poller {
                private let clock = Container.clock() // ← reported
                private let client: any Client

                init() {
                    client = Container.client() // ← reported
                }
            }
            """
        }
        Fails("Resolving a default argument") {
            """
            struct Poller {
                init(clock: AnyClock<Duration> = Container.clock()) {} // ← reported
            }
            """
        }

        Misses("Passing it straight to the type that keeps it") {
            "let plugin = HistoryPlugin(store: Container.historyStore())"
        }

        Fix("hold it with a macro, such as `@ConstructorInjected(Container.clock) var clock: AnyClock<Duration>`")

        Check { codebase in
            let initial = try await codebase.variableBindings.compactMap(\.initialValue?.location)
            let assigned = try await codebase.assignments.filter { $0.target.text != "_" }.map(\.value.location)
            Violations(
                matching: .keepsAResolvedFactory(initialValues: Set(initial), assignedValues: Set(assigned)),
                in: try await codebase.syntaxNodes(of: .functionCall)
            )
        }
    }
}

extension Matcher<SourceNode> {
    /// Matches a call of a factory on `Container` that is a default argument, a stored property's initial
    /// value, or what an initializer assigns. The two sets hold where the codebase's values start.
    fileprivate static func keepsAResolvedFactory(
        initialValues: Set<DeclarationLocation>, assignedValues: Set<DeclarationLocation>
    ) -> Matcher {
        Matcher("keep a dependency resolved by hand") { call in
            guard call.resolvesAFactory, let user = call.withEffects.parent else { return false }
            let start = call.withEffects.location
            return switch user.kind {
                case .functionParameter: true
                case .memberAccess: false
                case .variableDeclaration: initialValues.contains(start) && user.isAMemberOfAType
                default: assignedValues.contains(start) && call.isInAnInitializer
            }
        }
    }
}

extension SourceNode {
    fileprivate var resolvesAFactory: Bool { expression?.calledExpression?.text.wholeMatch(of: /Container\.\w+/) != nil }

    /// This call with the `try` and `await` in front of it.
    fileprivate var withEffects: SourceNode {
        ancestors.prefix { [.tryExpression, .awaitExpression].contains($0.kind) }.last ?? self
    }

    /// Whether this is declared in a type's body, inside `#if` too, and not in a function's or a getter's.
    fileprivate var isAMemberOfAType: Bool {
        let types: Set<Kind> = [.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]
        return ancestors.first { $0.kind != .conditionalCompilation }.map { types.contains($0.kind) } ?? false
    }

    /// Whether the nearest function, closure or property around this is an initializer.
    fileprivate var isInAnInitializer: Bool {
        let bodies: Set<Kind> = [.closureExpression, .functionDeclaration, .initializerDeclaration, .variableDeclaration]
        return ancestors.first { bodies.contains($0.kind) }?.kind == .initializerDeclaration
    }
}
