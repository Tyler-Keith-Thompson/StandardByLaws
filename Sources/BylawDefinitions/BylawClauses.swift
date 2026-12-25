public import Bylaws

extension Bylaw {
    /// Why the bylaw requires what it does. The first clause of a definition.
    public struct Because: Sendable {
        let text: String

        /// Creates the clause from one or two plain sentences.
        public init(_ text: String) { self.text = text }
    }

    /// A house rule or a piece of code the bylaw is taken from. A definition has at least one.
    public struct Precedent: Sendable {
        let text: String

        /// Creates the clause from where the precedent is and what it says.
        public init(_ text: String) { self.text = text }
    }

    /// Code that follows the bylaw, which its check must leave alone. A definition has at least one.
    public struct Passes: Sendable {
        let example: Example

        /// Creates the clause from what the code shows and the code, one or more Swift files that parse.
        public init(_ title: String, code: () -> String) {
            example = Example(verdict: .passes, title: title, code: code())
        }
    }

    /// Code that breaks the bylaw, which its check must report. A definition has at least one.
    ///
    /// End each line the check reports with `// ← reported`.
    public struct Fails: Sendable {
        let example: Example

        /// Creates the clause from what the code shows and the code, one or more Swift files that parse.
        public init(_ title: String, code: () -> String) {
            example = Example(verdict: .fails, title: title, code: code())
        }
    }

    /// Code that breaks the bylaw without its check seeing it. A definition may have any number.
    ///
    /// A bylaw reads source without type checking it, so some code gets past it. An example says which,
    /// and stops agreeing with the check (``Bylaw/disagreements()``) once the check does report it.
    public struct Misses: Sendable {
        let example: Example

        /// Creates the clause from what the code shows and the code, one or more Swift files that parse.
        public init(_ title: String, code: () -> String) {
            example = Example(verdict: .misses, title: title, code: code())
        }
    }

    /// How to fix a violation.
    public struct Fix: Sendable {
        let text: String

        /// Creates the clause from an instruction, which a report shows beside each violation.
        public init(_ text: String) { self.text = text }
    }

    /// What finds the violations in a codebase. The last clause of a definition.
    public struct Check: Sendable {
        let findings: @Sendable (Codebase, DeclarationLocation) async throws -> Rule.Findings

        /// Creates the clause from the check results in `body`, as a swift-bylaws `Rule` does.
        public init(
            @RuleResultBuilder _ body: @escaping @Sendable (Codebase) async throws -> some RuleResult
        ) {
            findings = { codebase, location in
                try await body(codebase).findings(reportedAt: location)
            }
        }
    }
}
