public import BylawDefinitions

extension Bylaw {
    /// Reports a stored `static` property that holds an instance of the class or actor declaring it.
    ///
    /// <doc:NoSharedSingletons> shows what that covers. An extension counts wherever the codebase
    /// declares its type. Where two types in other files share the name, it counts only if both are
    /// classes or actors.
    public static let noSharedSingletons = Bylaw(
        "no-shared-singletons",
        "Dependencies are injected, not reached through a shared instance"
    ) {
        Because("Code that reads a shared instance reaches past every seam, so a test can't replace it.")
        Precedent("ProjectTemplate, AGENTS.md: a protocol at every seam")

        Passes("A class with reference semantics and no shared instance") {
            "public final class Session {}"
        }
        Passes("A shared value") {
            "struct Point { static let zero = Point() }"
        }
        Passes("An instance no other file can reach") {
            """
            actor Store { private static let fallback = Store() }
            private final class Cache { static let shared = Cache() }
            """
        }
        Passes("An instance of another type, or a new one each time") {
            """
            final class Client {
                static let logger = Logger(label: "Client")
                static var fresh: Client { Client() }
            }
            """
        }
        Passes("An instance a test can replace for a scope") {
            "final class Client { @TaskLocal static var current = Client() }"
        }
        Passes("A global actor, whose shared instance the language requires") {
            "@globalActor actor Work { static let shared = Work() }"
        }

        Fails("A class that shares an instance of itself") {
            """
            final class Client {
                static let shared = Client() // ← reported
            }
            """
        }
        Fails("An extension that shares an instance, whatever its name") {
            """
            actor Store {}
            extension Store {
                static let live: Store = makeStore() // ← reported
            }
            """
        }

        Misses("A shared instance whose type a function, a module name or an alias hides") {
            """
            final class Client {
                static let shared = makeClient()
                static let live: App.Client = makeClient()
                static let other: Service = makeClient()
            }
            typealias Service = Client
            """
        }
        Misses("An extension of a type declared outside the codebase") {
            "extension URLSession { static let api = URLSession(configuration: .default) }"
        }

        Fix("take the value as a dependency, behind a protocol, instead of sharing an instance")

        Check { codebase in
            let declarations = try await SharedInstances(in: codebase)
            // Not `properties.violations(matching:)`, which warns about a codebase with no properties.
            Violations(matching: .isSharedInstance(among: declarations), in: try await codebase.properties)
        }
    }
}

extension Matcher<Property> {
    /// Matches stored static properties that code in other files can reach and that hold an instance
    /// of the class or actor declaring them.
    fileprivate static func isSharedInstance(among declarations: SharedInstances) -> Matcher {
        Matcher("be a shared instance of the type that declares it") { property in
            property.isStatic
                && property.visibility > .fileprivate
                && !property.hasAttribute("TaskLocal")
                && declarations.isInReachableReferenceType(property)
                && declarations.isStored(property)
                && declarations.holdsItsOwnType(property)
        }
    }
}
