public import BylawDefinitions

extension Bylaw {
    /// Reports a static or top-level variable that code in other files can change.
    ///
    /// <doc:NoGlobalVariables> shows what that covers.
    public static let noGlobalVariables = Bylaw(
        "no-global-variables",
        "No variable is global"
    ) {
        Because("Any code can change a global variable, so no function that reads one can be understood or tested alone.")
        Precedent("ProjectTemplate, AGENTS.md: no shared mutable state reached through globals")
        Precedent("Laminar, FlowHandle.swift: a static variable is a `@TaskLocal`")

        Passes("A constant") {
            "enum Limits { static let retries = 3 }"
        }
        Passes("A value set for one task") {
            "enum Request { @TaskLocal static var id: String? }"
        }
        Passes("A computed property") {
            "enum Limits { static var retries: Int { 3 } }"
        }
        Passes("A property whose value a macro supplies") {
            "extension Tag { @Tag static var slow: Self }"
        }
        Passes("A variable that only its own file can change") {
            """
            enum Console {
                private static var associationKey: UInt8 = 0
                private(set) static var isCapturing = false
            }
            """
        }
        Passes("A script's own variables") {
            """
            // main.swift
            var failures: [String] = []
            """
        }

        Fails("A static variable") {
            """
            enum Settings {
                static var language = "en" // ← reported
            }
            """
        }
        Fails("A top-level variable") {
            "nonisolated(unsafe) var isRunning = false // ← reported"
        }
        Fails("A variable isolated to an actor, which any code on that actor can still change") {
            """
            final class Notifications {
                @MainActor static var latest: String? // ← reported
            }
            """
        }

        Misses("A constant that holds an object whose state can change") {
            """
            final class Cache { var entries: [String: Int] = [:] }
            enum Storage { static let cache = Cache() }
            """
        }

        Fix("pass the value to the code that needs it, or make it a `@TaskLocal`")

        Check { codebase in
            let hidden = try await codebase.types.filter { $0.visibility <= .fileprivate }
            Violations(matching: .isGlobalVariable(outside: hidden), in: try await codebase.properties)
        }
    }
}

extension Matcher<Property> {
    /// Matches stored variables, static or at the top level, that code in other files can change.
    /// `hidden` are the types other files can't reach.
    fileprivate static func isGlobalVariable(outside hidden: [NominalType]) -> Matcher {
        Matcher("be a global variable") { property in
            property.isGlobal
                && !property.isConstant
                && property.visibility > .fileprivate
                && !property.hasAttribute("TaskLocal")
                && property.isStored
                && property.startsWithAValue
                && !property.isSetOnlyInItsFile
                && !hidden.contains(where: property.isDeclared(in:))
        }
    }
}

extension Property {
    fileprivate var isGlobal: Bool {
        guard enclosingTypeName == nil else { return isStatic }
        // Top-level code runs in main.swift, so what it declares is the script's own.
        return location.filePath.split(separator: "/").last != "main.swift"
    }

    /// Whether the variable starts with a value, if only an optional's `nil`. Swift accepts a global
    /// variable without one only when a macro on it, such as `@Tag`, computes its value.
    fileprivate var startsWithAValue: Bool {
        type?.isOptional == true || (try? tokens.contains { $0.text == "=" }) == true
    }

    /// Whether the variable is `private(set)` or `fileprivate(set)`, which `visibility` leaves out.
    fileprivate var isSetOnlyInItsFile: Bool {
        // The property's own source starts at its name: what declares it is in the tokens before.
        sequence(state: try? tokens.first) { token in
            token = token?.previous
            return token?.text
        }
        .prefix(while: Self.declarationTokens.contains)
        .reversed().joined().contains("private(set)")
    }

    private static let declarationTokens: Set = [
        "var", "static", "weak", "nonisolated", "unsafe", "(", ")", "set",
        "private", "fileprivate", "internal", "package", "public",
    ]

    /// Whether the property is a member of `type`, or of a type nested in it.
    fileprivate func isDeclared(in type: NominalType) -> Bool {
        guard type.location.filePath == location.filePath, let enclosingTypeName else { return false }
        return "\(enclosingTypeName).".hasPrefix("\(type.qualifiedName).")
    }
}
