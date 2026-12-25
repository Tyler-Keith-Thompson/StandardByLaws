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

        /// The code: a Swift file, or several, each under a comment with its path. Each line the bylaw must
        /// report ends with `// ← reported`.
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

extension Bylaw.Example {
    /// One of the files an example's code holds.
    struct File: Hashable {
        /// Where the file is, from the project's root.
        let path: String

        /// What the file holds.
        let code: String

        /// How many of the example's lines come before the file's first.
        let linesBefore: Int
    }

    /// The files the code holds.
    ///
    /// Code whose first line is a comment with nothing but a Swift file's path, such as `// Package.swift`,
    /// is a project: each such comment starts a file. Any other code is one file.
    var files: [File] {
        let lines = code.split(separator: "\n", omittingEmptySubsequences: false)
        let headings = lines.indices.filter { lines[$0].pathInComment != nil }
        guard headings.first == lines.startIndex else {
            return [File(path: "Example.swift", code: code, linesBefore: 0)]
        }
        return zip(headings, headings.dropFirst() + [lines.endIndex]).map { heading, end in
            File(
                path: lines[heading].pathInComment ?? "",
                code: lines[(heading + 1) ..< end].joined(separator: "\n"),
                linesBefore: heading + 1
            )
        }
    }
}

extension Substring {
    /// The path, when the line is a comment that holds a Swift file's path and nothing else.
    fileprivate var pathInComment: String? {
        guard hasPrefix("// "), hasSuffix(".swift") else { return nil }
        let path = dropFirst(3)
        return path.contains(" ") ? nil : String(path)
    }
}
