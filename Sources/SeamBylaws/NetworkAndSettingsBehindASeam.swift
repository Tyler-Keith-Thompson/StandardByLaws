public import BylawDefinitions

extension Bylaw {
    /// Reports code that uses `URLSession.shared` or `UserDefaults.standard` where no test can replace it.
    ///
    /// <doc:NetworkAndSettingsBehindASeam> shows what that covers.
    public static let networkAndSettingsBehindASeam = Bylaw(
        "network-and-settings-behind-a-seam",
        "The network and stored settings are reached through a seam"
    ) {
        Because("A test of this code would call a real server, or read settings that an earlier run left behind.")
        Precedent("ProjectTemplate, AGENTS.md: a protocol at every seam")
        Precedent("DebugDrawer, TweakStorage.swift: storage takes its `UserDefaults`, and defaults to the standard ones")

        Passes("A default that a caller can replace") {
            """
            struct Storage {
                let defaults: UserDefaults
                var session = URLSession.shared
                init(defaults: UserDefaults = UserDefaults.standard) { self.defaults = defaults }
            }
            """
        }
        Passes("A type behind a protocol that a test can replace") {
            """
            protocol HTTPClient { func send(_ request: URLRequest) async throws -> Data }
            struct _HTTPClient: HTTPClient {
                func send(_ request: URLRequest) async throws -> Data {
                    try await URLSession.shared.data(for: request).0
                }
            }
            """
        }
        Passes("A dependency registered for others to use") {
            "extension Container { static let settings = Factory { UserDefaults.standard } }"
        }

        Fails("Reaching for them where they are used") {
            """
            struct Profile {
                func load(_ url: URL) async throws -> Data {
                    try await URLSession.shared.data(from: url).0 // ← reported
                }
                var name: String? { UserDefaults.standard.string(forKey: "name") } // ← reported
            }
            """
        }
        Fails("An initializer that leaves its caller no choice") {
            """
            struct Client {
                let session: URLSession
                init() { session = URLSession.shared } // ← reported
            }
            """
        }
        Fails("A type whose only protocol comes from elsewhere, which may not be a seam") {
            """
            struct Badge: View {
                var body: some View { Text(UserDefaults.standard.string(forKey: "name") ?? "") } // ← reported
            }
            """
        }

        Misses("Leaving out the type's name") {
            """
            func makeClient() -> Client {
                Client(session: .shared)
            }
            """
        }

        Fix("take the `URLSession` or `UserDefaults` as a dependency, or use it only in a type behind a protocol")

        Check { codebase in
            Violations(
                matching: .useASystemService(outside: try await codebase.typesATestCanReplace, and: try await codebase.testFiles),
                in: try await codebase.syntaxNodes(of: .memberAccess)
            )
        }
    }
}

extension Matcher<SourceNode> {
    /// Matches the shared session or settings in the body of a function or computed property, outside the
    /// types called `replaceable` and the files at `tests`.
    fileprivate static func useASystemService(outside replaceable: Set<String>, and tests: Set<String>) -> Matcher {
        Matcher("use the shared session or settings") { access in
            ["URLSession.shared", "UserDefaults.standard"].contains(access.text)
                && !tests.contains(access.location.filePath)
                && access.isInABody
                && !access.isSupplied
                && replaceable.isDisjoint(with: access.enclosingTypes)
        }
    }
}
