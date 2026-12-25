extension Bylaw {
    /// The clauses of a definition so far, of which `Latest` was the last.
    ///
    /// The type of the last clause is what decides which may come next, so the compiler refuses a
    /// definition with a clause missing or out of place.
    public struct Clauses<Latest: Sendable>: Sendable {
        let latest: Latest
        let contents: Contents
    }

    /// What the clauses of a definition say.
    struct Contents: Sendable {
        var reason = ""
        var precedents: [String] = []
        var examples: [Example] = []
        var fix = ""
    }

    /// Collects a definition's clauses, in the one order they may come in.
    @resultBuilder
    public enum Builder {
        /// Starts a definition with its reason.
        public static func buildPartialBlock(first: Because) -> Clauses<Because> {
            Clauses(latest: first, contents: Contents(reason: first.text))
        }

        /// Adds the first precedent.
        public static func buildPartialBlock(accumulated: Clauses<Because>, next: Precedent) -> Clauses<Precedent> {
            accumulated.followed(by: next) { $0.precedents.append(next.text) }
        }

        /// Adds another precedent.
        public static func buildPartialBlock(accumulated: Clauses<Precedent>, next: Precedent) -> Clauses<Precedent> {
            accumulated.followed(by: next) { $0.precedents.append(next.text) }
        }

        /// Adds the first passing example.
        public static func buildPartialBlock(accumulated: Clauses<Precedent>, next: Passes) -> Clauses<Passes> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds another passing example.
        public static func buildPartialBlock(accumulated: Clauses<Passes>, next: Passes) -> Clauses<Passes> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds the first failing example.
        public static func buildPartialBlock(accumulated: Clauses<Passes>, next: Fails) -> Clauses<Fails> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds another failing example.
        public static func buildPartialBlock(accumulated: Clauses<Fails>, next: Fails) -> Clauses<Fails> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds the first example the check misses.
        public static func buildPartialBlock(accumulated: Clauses<Fails>, next: Misses) -> Clauses<Misses> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds another example the check misses.
        public static func buildPartialBlock(accumulated: Clauses<Misses>, next: Misses) -> Clauses<Misses> {
            accumulated.followed(by: next) { $0.examples.append(next.example) }
        }

        /// Adds the fix after the failing examples.
        public static func buildPartialBlock(accumulated: Clauses<Fails>, next: Fix) -> Clauses<Fix> {
            accumulated.followed(by: next) { $0.fix = next.text }
        }

        /// Adds the fix after the examples the check misses.
        public static func buildPartialBlock(accumulated: Clauses<Misses>, next: Fix) -> Clauses<Fix> {
            accumulated.followed(by: next) { $0.fix = next.text }
        }

        /// Completes the definition with its check.
        public static func buildPartialBlock(accumulated: Clauses<Fix>, next: Check) -> Clauses<Check> {
            accumulated.followed(by: next) { _ in }
        }

        /// Returns the completed definition.
        public static func buildFinalResult(_ clauses: Clauses<Check>) -> Clauses<Check> { clauses }
    }
}

// The compiler picks these only when nothing above fits, and reports their message where the order
// breaks. Each carries on from the misplaced clause, so a missing one is one error.
extension Bylaw.Builder {
    @available(*, unavailable, message: "a bylaw starts with Because")
    public static func buildPartialBlock<First>(first: First) -> Bylaw.Clauses<First> {
        Bylaw.Clauses(latest: first, contents: Bylaw.Contents())
    }

    @available(*, unavailable, message: "a bylaw's clauses are Because, Precedent (one or more), Passes (one or more), Fails (one or more), Misses (any number), Fix and Check, in that order")
    public static func buildPartialBlock<Latest, Next>(accumulated: Bylaw.Clauses<Latest>, next: Next) -> Bylaw.Clauses<Next> {
        Bylaw.Clauses(latest: next, contents: accumulated.contents)
    }

    @available(*, unavailable, message: "a bylaw ends with Check")
    public static func buildFinalResult<Latest>(_ clauses: Bylaw.Clauses<Latest>) -> Bylaw.Clauses<Bylaw.Check> {
        Bylaw.Clauses(latest: Bylaw.Check { _ in }, contents: clauses.contents)
    }
}

extension Bylaw.Clauses {
    fileprivate func followed<Next>(
        by next: Next,
        adding add: (inout Bylaw.Contents) -> Void
    ) -> Bylaw.Clauses<Next> {
        var contents = contents
        add(&contents)
        return Bylaw.Clauses<Next>(latest: next, contents: contents)
    }
}
