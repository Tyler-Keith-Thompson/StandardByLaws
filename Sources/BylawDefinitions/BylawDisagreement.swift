public import Bylaws

extension Bylaw {
    /// An example that says one thing about a bylaw while its check does another.
    public struct Disagreement: Hashable, Sendable {
        /// The example.
        public let example: Example

        /// The lines the example marks `// ← reported`, from 1, in order.
        public let expectedLines: [Int]

        /// The lines the check reports, from 1, in order. A violation reported outside the example's files is
        /// on line 0.
        public let reportedLines: [Int]
    }

    /// The examples that the bylaw's check disagrees with, in order: none, for a sound definition.
    ///
    /// An example agrees when the check reports exactly the lines it marks `// ← reported`. A `Fails`
    /// example that marks no line never agrees, and neither does any other example that marks one.
    /// Test a bylaw of your own in one line:
    ///
    /// ```swift
    /// #expect(try await bylaw.disagreements().isEmpty)
    /// ```
    ///
    /// - Throws: A `RuleError` if an example doesn't parse, or the check itself throws.
    public func disagreements() async throws(RuleError) -> [Disagreement] {
        var disagreements: [Disagreement] = []
        for example in examples {
            let disagreement = Disagreement(
                example: example,
                expectedLines: example.markedLines,
                reportedLines: try await reportedLines(in: example)
            )
            if !disagreement.isAgreement { disagreements.append(disagreement) }
        }
        return disagreements
    }

    private func reportedLines(in example: Example) async throws(RuleError) -> [Int] {
        let project: Example.Project
        do { project = try Example.Project(example.files) } catch { throw RuleError(rule: id, cause: .other(error)) }
        defer { project.remove() }
        // A check that never reads the code would let an example that doesn't parse through.
        do { try await project.codebase.prepare() } catch { throw RuleError(rule: id, cause: .codebase(error)) }
        let offenders = try await rule(for: project.codebase).violations().offenders
        return Set(offenders.map { project.line(of: $0.location) }).sorted()
    }
}

extension Bylaw.Disagreement {
    fileprivate var isAgreement: Bool { expectedLines == reportedLines && marksWhatItShould }

    /// Whether the example marks a line exactly when it shows code the check reports.
    fileprivate var marksWhatItShould: Bool { expectedLines.isEmpty == (example.verdict != .fails) }
}

extension Bylaw.Disagreement: CustomStringConvertible {
    /// The example's title and what's wrong with it.
    public var description: String {
        let problem = switch (marksWhatItShould, example.verdict) {
        case (true, _): "marks lines \(expectedLines), but the check reports \(reportedLines)"
        case (false, .fails): "fails, so it must mark a line \(Bylaw.Example.marker)"
        case (false, .passes), (false, .misses): "isn't reported, so it must not mark lines \(expectedLines)"
        }
        return "\"\(example.title)\" \(problem)"
    }
}
