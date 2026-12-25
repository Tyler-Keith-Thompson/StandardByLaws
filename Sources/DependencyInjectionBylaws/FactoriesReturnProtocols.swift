public import BylawDefinitions

extension Bylaw {
    /// Reports a factory in an extension of `Container` whose type is an implementation, `_Search`,
    /// where it could be the protocol, `Search`.
    ///
    /// <doc:FactoriesReturnProtocols> shows what that covers. An implementation is a type whose name starts
    /// with an underscore, or one that conforms to a protocol of the same codebase.
    public static let factoriesReturnProtocols = Bylaw(
        "factories-return-protocols",
        "A factory returns the protocol, not the type that implements it"
    ) {
        Because("Only what the factory returns can be registered in its place, so a mock doesn't fit an implementation.")
        Precedent("ProjectTemplate, AGENTS.md: a `Factory` on `Container` returns the conformer as the protocol")

        Passes("An implementation returned as its protocol") {
            """
            extension Container {
                static let search = Factory { _Search() as any Search }
                static let store: SyncFactory<any Store> = Factory { _Store() }
                static let cache = Factory { () -> any Cache in _Cache() }
            }
            """
        }
        Passes("A type with no protocol to return") {
            """
            extension Container {
                static let clock = Factory { AnyClock(ContinuousClock()) }
                static let logger = Factory { Logger(label: "Search") }
            }
            """
        }

        Fails("An implementation returned as itself") {
            """
            protocol Store {}
            struct DiskStore: Store {}

            extension Container {
                static let search = Factory { _Search() } // ← reported
                static let store = Factory(scope: .cached) { DiskStore() } // ← reported
            }
            """
        }

        Misses("An implementation made before the closure's last line") {
            """
            extension Container {
                static let search = Factory {
                    let search = _Search()
                    return search
                }
            }
            """
        }

        Fix("return it as the protocol, such as `Factory { _Search() as any Search }`")

        Check { codebase in
            let protocols = Set(try await codebase.protocols.map(\.name))
            let conformers = try await codebase.types.filter { !protocols.isDisjoint(with: $0.allInheritedTypes) }
            Violations(
                matching: .returnsAnImplementation(amongst: Set(conformers.map(\.name))),
                in: try await codebase.syntaxNodes(of: .variableDeclaration)
            )
        }
    }
}

extension Matcher<SourceNode> {
    /// Matches factories on `Container` that return one of `conformers`, or a type named `_Name`, as itself.
    fileprivate static func returnsAnImplementation(amongst conformers: Set<String>) -> Matcher {
        Matcher("return an implementation") { property in
            guard property.isInAnExtensionOfContainer, !property.declaresItsType else { return false }
            guard let type = property.typeItsFactoryMakes else { return false }
            return type.hasPrefix("_") || conformers.contains(type)
        }
    }
}

extension SourceNode {
    fileprivate var isInAnExtensionOfContainer: Bool {
        ancestors.first { $0.kind == .extensionDeclaration }?.text.firstMatch(of: /\bextension (?:\w+\.)?Container\b/) != nil
    }

    fileprivate var declaresItsType: Bool { text.prefixMatch(of: /[^={]*\b(?:let|var) \w+\s*:/) != nil }

    /// Whether this closure's signature says what it returns, as in `{ () -> any Search in _Search() }`.
    private var declaresItsResult: Bool { text.prefixMatch(of: /\{[^{}]*->[^{}]*\sin\s/) != nil }

    /// The type whose initializer is the last thing the closure of this property's `Factory` calls.
    fileprivate var typeItsFactoryMakes: String? {
        guard let factory = children.first(where: { $0.kind == .functionCall }),
              factory.expression?.calledExpression?.text == "Factory",
              let closure = factory.children.last(where: { $0.kind == .closureExpression }),
              !closure.declaresItsResult,
              let made = closure.children.last?.withoutEffects,
              // A cast isn't a node of its own, so it is only in the closure's text, after the call.
              let end = closure.text.ranges(of: made.text).last?.upperBound,
              closure.text[end...].prefixMatch(of: /\s*as\b/) == nil
        else { return nil }
        return made.expression?.calledExpression?.text.replacing(/\.init$/, with: "")
    }

    /// The expression that this `return`, `try` or `await` is for.
    private var withoutEffects: SourceNode {
        [.returnStatement, .tryExpression, .awaitExpression].contains(kind) ? children.first?.withoutEffects ?? self : self
    }
}
