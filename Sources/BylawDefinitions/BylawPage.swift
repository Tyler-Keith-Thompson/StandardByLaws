// `package`: only this package's own catalogs are written from these (`just bylaw-docs`). They would
// become public once an adopter publishes a page for a bylaw of its own.
extension Bylaw {
    /// The last line of every page `just bylaw-docs` writes, which tells one from a hand-written page.
    package static let pageNotice = "<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->"

    /// The bylaw's page for a DocC catalog, as Markdown.
    package var page: String {
        let sections: [String?] = [
            "# \(requirement.asProse)",
            reason.asProse,
            "## Overview",
            """
            Reports name this bylaw `\(id)`. It reports each line marked `\(Example.marker)`. Its tests check \
            every example below.
            """,
            section("Passes", showing: .passes),
            section("Fails", showing: .fails),
            section("Misses", showing: .misses, introduction: "This code breaks the bylaw, but the check can't see it."),
            "## How to fix it",
            fix.asSentence.asProse,
            "## Precedent",
            precedents.map { "- \($0.asProse)" }.joined(separator: "\n"),
            Self.pageNotice,
        ]
        return sections.compactMap(\.self).joined(separator: "\n\n") + "\n"
    }

    /// The page's name, without its extension: `NoSharedSingletons` for `no-shared-singletons`.
    package var pageName: String {
        id.rawValue.split(separator: "-").map(\.capitalizingFirstLetter).joined()
    }

    /// Where the page is, from the package's root: in the catalog of the module that defines the bylaw.
    ///
    /// The bylaw must be defined under `Sources/<Module>`.
    package var pagePath: String {
        let folders = location.filePath.split(separator: "/").dropLast()
        let module = folders.lastIndex(of: "Sources").map { folders[($0 + 1)...] }?.first ?? ""
        return "Sources/\(module)/\(module).docc/\(pageName).md"
    }

    private func section(_ title: String, showing verdict: Example.Verdict, introduction: String? = nil) -> String? {
        let shown = examples.filter { $0.verdict == verdict }
        guard !shown.isEmpty else { return nil }
        return (["## \(title)", introduction].compactMap(\.self) + shown.map(\.section)).joined(separator: "\n\n")
    }
}

extension Bylaw.Example {
    fileprivate var section: String {
        """
        ### \(title.asProse)

        \(fence)swift
        \(code)
        \(fence)
        """
    }

    /// Longer than any run of backticks in the code, which would otherwise end the block early.
    private var fence: String {
        let longestRun = code.split { $0 != "`" }.map(\.count).max() ?? 0
        return String(repeating: "`", count: max(3, longestRun + 1))
    }
}

extension StringProtocol {
    fileprivate var capitalizingFirstLetter: String { prefix(1).uppercased() + dropFirst() }

    /// The text with what DocC would take for HTML (`Factory<Client>`) or a directive (`@Injected`)
    /// escaped, outside code spans.
    fileprivate var asProse: String {
        String(self).split(separator: "`", omittingEmptySubsequences: false).map(String.init).enumerated()
            .map { index, text -> String in
                guard index.isMultiple(of: 2) else { return text }
                return text.replacing("<", with: "\\<").replacing("@", with: "\\@")
            }
            .joined(separator: "`")
    }

    fileprivate var asSentence: String { capitalizingFirstLetter + (hasSuffix(".") ? "" : ".") }
}
