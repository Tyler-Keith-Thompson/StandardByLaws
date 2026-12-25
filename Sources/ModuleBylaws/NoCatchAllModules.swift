public import BylawDefinitions

extension Bylaw {
    /// Reports an import of a module with a name that fits any code, such as `Core` or `Utilities`.
    ///
    /// <doc:NoCatchAllModules> shows what that covers.
    public static let noCatchAllModules = Bylaw(
        "no-catch-all-modules",
        "A module is named for what it holds"
    ) {
        Because("Anything fits in a module called `Utilities`, so everything ends up there and every module depends on it.")
        Precedent("ProjectTemplate, AGENTS.md: no catch-all modules (\"Core\", \"Utilities\")")

        Passes("Modules named for their job") {
            """
            import Persistence
            import SearchService
            """
        }
        Passes("A name that says whose core it is") {
            "import CurtainCore"
        }

        Fails("Modules whose names fit any code") {
            """
            import Common // ← reported
            import Core // ← reported
            import Helpers // ← reported
            import Utilities // ← reported
            """
        }

        Misses("A catch-all module that nothing imports") {
            "// Sources/Utilities/Strings.swift"
        }

        Fix("name the module for what it holds, and split it if no one name fits")

        Check { codebase in
            Violations(matching: .nameACatchAllModule, in: try await codebase.imports)
        }
    }
}

extension Matcher<Import> {
    /// Matches imports of a catch-all module, or of one declaration in it.
    fileprivate static var nameACatchAllModule: Matcher {
        Matcher("name a catch-all module") {
            ["Common", "Core", "Helpers", "Utilities", "Utils"].contains($0.moduleName)
        }
    }
}
