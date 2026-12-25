public import BylawDefinitions

extension Bylaw {
    /// Reports a public type that implements a protocol of the same codebase and is named after it:
    /// `_Search`, `LiveSearch` or `SearchImpl` for `Search`.
    ///
    /// <doc:HiddenImplementations> shows what that covers.
    public static let hiddenImplementations = Bylaw(
        "hidden-implementations",
        "Callers see a protocol, and not the type that implements it"
    ) {
        Because("Code that can name the implementation can depend on it, and then nothing else can take its place.")
        Precedent("ProjectTemplate, AGENTS.md: a production conformer is internal and named `_SearchService`")

        Passes("An implementation only its own package can name") {
            """
            public protocol Search {}
            struct _Search: Search {}
            package struct LiveSearch: Search {}
            """
        }
        Passes("A public choice among several, with a name of its own") {
            """
            public protocol Cache {}
            public struct WeakCache: Cache {}
            """
        }
        Passes("A default, which a public default argument needs to name") {
            """
            public protocol Retrying {}
            public struct DefaultRetrying: Retrying {}
            """
        }

        Fails("A public implementation, named after its protocol") {
            """
            public protocol Search {}
            public struct _Search: Search {} // ← reported
            public struct LiveSearch: Search {} // ← reported
            public struct SearchImpl: Search {} // ← reported
            """
        }

        Misses("An implementation named another way") {
            """
            public protocol Search {}
            public struct NetworkSearch: Search {}
            """
        }

        Fix("make the type internal, and give callers the protocol")

        Check { codebase in
            let protocols = Set(try await codebase.protocols.map(\.name))
            Violations(matching: .isPublicImplementation(ofOneOf: protocols), in: try await codebase.types)
        }
    }
}

extension Matcher<NominalType> {
    /// Matches public types that conform to the protocol they are named after.
    fileprivate static func isPublicImplementation(ofOneOf protocols: Set<String>) -> Matcher {
        Matcher("be a public implementation of the protocol it is named after") { type in
            type.visibility >= .public
                && type.name.protocolsNamedAfter.contains { protocols.contains($0) && type.conforms(to: $0) }
        }
    }
}

extension String {
    /// The names a protocol would have if this were its implementation's name.
    fileprivate var protocolsNamedAfter: [String] {
        [
            hasPrefix("_") ? String(dropFirst()) : nil,
            hasPrefix("Live") ? String(dropFirst("Live".count)) : nil,
            hasSuffix("Impl") ? String(dropLast("Impl".count)) : nil,
        ].compactMap(\.self)
    }
}
