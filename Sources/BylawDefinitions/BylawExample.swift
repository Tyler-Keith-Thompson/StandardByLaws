extension Bylaw {
    /// Code that shows what a bylaw reports or leaves alone.
    public struct Example: Hashable, Sendable {
        /// What a bylaw makes of an example.
        public enum Verdict: Hashable, Sendable {
            /// The code follows the bylaw.
            case passes
            /// The code breaks the bylaw, and the check reports it.
            case fails
            /// The code breaks the bylaw, and the check doesn't see it.
            case misses
        }

        /// What the bylaw makes of the code.
        public let verdict: Verdict

        /// What the code shows.
        public let title: String

        /// The code, a whole Swift file. Each line the bylaw must report ends with `// ← reported`.
        public let code: String

        package init(verdict: Verdict, title: String, code: String) {
            self.verdict = verdict
            self.title = title
            self.code = code
        }
    }
}

extension Bylaw.Example {
    /// The comment that ends a line the bylaw must report.
    static let marker = "// ← reported"

    /// The numbers of the lines that end with the marker, from 1, in order.
    package var markedLines: [Int] {
        code.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .filter { $0.element.hasSuffix(Self.marker) }
            .map { $0.offset + 1 }
    }
}
