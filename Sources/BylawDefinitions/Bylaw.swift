public import Bylaws

/// An architecture check and its explanation, written as one definition.
///
/// A definition says what the bylaw requires and why, shows code that passes and code that fails, and
/// checks a codebase. Its examples are its tests (``disagreements()``) and its documentation.
///
/// Write one in an extension of `Bylaw`, where its clauses go by their short names. The clauses come in
/// one order, and a definition that leaves one out doesn't compile: ``Because``, ``Precedent``,
/// ``Passes``, ``Fails``, ``Misses``, ``Fix`` and ``Check``. `Precedent`, `Passes` and `Fails` may
/// repeat, and `Misses` may be left out. <doc:WritingABylaw> shows one.
public struct Bylaw: Identifiable, Sendable {
    /// The stable name that reports and baselines use, such as `no-shared-singletons`.
    public let id: Rule.ID

    /// What the bylaw requires, as one plain sentence.
    public let requirement: String

    /// Why the bylaw requires it.
    public let reason: String

    /// The house rules, or the code, that the bylaw is taken from.
    public let precedents: [String]

    /// The code that passes, then the code that fails, then the code the check misses.
    public let examples: [Example]

    /// How to fix a violation, which a report shows beside it.
    public let fix: String

    /// Where the bylaw is defined.
    public let location: DeclarationLocation

    /// Whether a violation fails the run, as it does unless a group makes the bylaw advisory.
    public internal(set) var enforcement = Enforcement.enforced

    private let check: Check

    /// Creates a bylaw from its definition.
    ///
    /// - Parameters:
    ///   - id: The stable name that reports and baselines use, in words joined by hyphens.
    ///   - requirement: What the bylaw requires, as one plain sentence.
    ///   - filePath: The file the bylaw is defined in.
    ///   - line: The line the bylaw is defined on.
    ///   - definition: The bylaw's clauses, in order.
    public init(
        _ id: Rule.ID,
        _ requirement: String,
        filePath: String = #filePath,
        line: Int = #line,
        @Builder definition: () -> Clauses<Check>
    ) {
        let clauses = definition()
        self.id = id
        self.requirement = requirement
        reason = clauses.contents.reason
        precedents = clauses.contents.precedents
        examples = clauses.contents.examples
        fix = clauses.contents.fix
        location = DeclarationLocation(filePath: filePath, line: line, column: 1)
        check = clauses.latest
    }

    /// The rule that checks `codebase`, to report from a test.
    ///
    /// The rule takes the bylaw's id, its requirement as its name, its fix as its hint, and the place it
    /// is defined as its location. It is enforced as ``enforcement`` says. It reads the codebase when it
    /// runs, and throws a `RuleError` if it can't read or parse a source.
    public func rule(for codebase: Codebase) -> Rule {
        Rule(id, requirement, enforcement: enforcement, hint: fix, location: location) {
            try await check.findings(codebase, location)
        }
    }
}

extension Bylaw: CustomStringConvertible {
    /// What the bylaw requires.
    public var description: String { requirement }
}
