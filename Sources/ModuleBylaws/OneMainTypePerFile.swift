public import BylawDefinitions

extension Bylaw {
    /// Reports a file that holds more than one main type, or whose main type isn't the one it is named for.
    ///
    /// <doc:OneMainTypePerFile> shows what that covers.
    public static let oneMainTypePerFile = Bylaw(
        "one-main-type-per-file",
        "A file holds one main type, and is named for it"
    ) {
        Because("A second type in `User.swift` is one that nobody finds by its file's name.")
        Precedent("ProjectTemplate, AGENTS.md: small files, one main type each")

        Passes("A protocol beside its implementation") {
            """
            // SearchService.swift
            protocol SearchService {}
            struct _SearchService: SearchService {}
            """
        }
        Passes("A type with the smaller ones it needs") {
            """
            // User.swift
            struct User { enum Role {} }
            struct InvalidUser: Error {}
            private struct Record {}
            """
        }
        Passes("An extension") {
            """
            // User+Search.swift
            extension User {}
            """
        }

        Fails("Two main types") {
            """
            // User.swift
            struct User {}
            struct Account {} // ← reported
            """
        }
        Fails("A type in a file named for another") {
            """
            // User.swift
            struct Account {} // ← reported
            """
        }

        Fix("give each type a file of its own, named for it")

        Check { codebase in
            let misplaced = try await codebase.misplacedTypes
            let types = try await codebase.types
            let protocols = try await codebase.protocols
            Violations(rule: "have a file named for them", offenders: types.filter { misplaced.contains($0.location) }, checkedCount: types.count)
            Violations(rule: "have a file named for them", offenders: protocols.filter { misplaced.contains($0.location) }, checkedCount: protocols.count)
        }
    }
}
