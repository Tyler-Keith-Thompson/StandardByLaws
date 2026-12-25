// Every bylaw the package defines, checked against its own examples and its own page. `[Bylaw].all`
// (StandardByLawsTestSupport) lists them, and the first test fails when it leaves one out. The sources and
// pages are the checkout's own, which Bazel stages (SOURCE_READING_TESTS in scripts/modules.py).

import Foundation
import StandardByLaws
import StandardByLawsTestSupport
import Synchronization
import Testing

@Suite("Every bylaw", .timeLimit(.minutes(1)))
struct EveryBylawTests {
    // `Because` opens every definition, so its calls count them however the bylaw itself is created.
    @Test("Every definition under Sources is in [Bylaw].all")
    func listed() async throws {
        let codebase = Codebase(root: .automatic(), including: ["Sources/**"])
        let actual = Dictionary(grouping: [Bylaw].all, by: \.location.fileName).mapValues(\.count)

        let definitions = try await codebase.calls.filter { $0.calledExpression.split(separator: ".").last == "Because" }
        let expected = Dictionary(grouping: definitions, by: \.location.fileName).mapValues(\.count)

        #expect(!expected.isEmpty)
        #expect(actual == expected, "Add the bylaw to its group, and a new group to [Bylaw].all")
    }

    @Test("[Bylaw].generic holds every bylaw of the modules the umbrella imports, and none of the opt-in ones")
    func generic() async throws {
        // The umbrella's imports are generated from the module graph, which leaves the opt-in modules out.
        let umbrella = Codebase(root: .automatic(), including: ["Sources/StandardByLaws/StandardByLaws.swift"])
        let catalogs = try await umbrella.imports.map { "Sources/\($0.name)/\($0.name).docc/" }
        let expected = Set([Bylaw].all.filter { bylaw in catalogs.contains { bylaw.pagePath.hasPrefix($0) } }.map(\.id))

        let actual = Set([Bylaw].generic.map(\.id))

        #expect(!expected.isEmpty)
        #expect(actual == expected, "Add a generic module's group to [Bylaw].generic, and no opt-in one")
    }

    @Test("No two bylaws share an id or a page")
    func ids() {
        let ids = [Bylaw].all.map(\.id)
        let pages = [Bylaw].all.map(\.pagePath)

        #expect(Set(ids).count == ids.count)
        #expect(Set(pages).count == pages.count, "Two ids name the same page")
    }

    @Test("No part of a definition is blank", arguments: [Bylaw].all)
    func texts(bylaw: Bylaw) {
        #expect(bylaw.blankParts.isEmpty)
    }

    @Test("The bylaw reports its failing examples at the marked lines, and nothing in the others", arguments: [Bylaw].all)
    func examples(bylaw: Bylaw) async throws {
        let actual = try await bylaw.disagreements()

        #expect(actual.isEmpty)
    }

    @Test("This package follows the bylaw", arguments: [Bylaw].all)
    func ownSources(bylaw: Bylaw) async throws {
        let codebase = Codebase(root: .automatic(), including: ["Sources/**"])
        // Every bylaw passes on no files at all.
        try #require(try await !codebase.files.isEmpty)

        try await bylaw.rule(for: codebase).report()
    }

    // `selection.violations(matching:)` warns when it selects nothing, so a check written that way would warn
    // in every project that has none of what it looks for. The warning is an issue recorded in the running
    // test, which passes all the same, so this collects every issue.
    @Test("The bylaw has nothing to say about a codebase with nothing to check", arguments: [Bylaw].all, [
        [:], ["Empty.swift": ""],
    ])
    func nothingToCheck(bylaw: Bylaw, sources: [String: String]) async throws {
        let codebase = Codebase(root: .sources(sources))
        let issues = Mutex<[String]>([])

        try await withKnownIssue(isIntermittent: true) {
            let findings = try await bylaw.rule(for: codebase).findings()
            #expect(findings.warnings.isEmpty)
            #expect(findings.violations.offenders.isEmpty)
        } matching: { issue in
            issues.withLock { $0.append("\(issue)") }
            return true
        }

        #expect(issues.withLock(\.self).isEmpty)
    }

    @Test("The bylaw's page is the one its definition renders to, and its module's landing page lists it", arguments: [Bylaw].all)
    func page(bylaw: Bylaw) throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let page = root.appending(path: bylaw.pagePath)
        let catalog = page.deletingLastPathComponent()
        let landingPage = catalog.appending(path: catalog.deletingPathExtension().lastPathComponent + ".md")

        let actual = try? String(contentsOf: page, encoding: .utf8)
        let listing = try String(contentsOf: landingPage, encoding: .utf8)

        #expect(actual == bylaw.page, "\(bylaw.pagePath) is stale or missing: run `just bylaw-docs`")
        #expect(listing.contains("- <doc:\(bylaw.pageName)>"), "\(landingPage.lastPathComponent) doesn't list it")
    }

    @Test("Every page written from a definition belongs to a bylaw")
    func leftoverPages() throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources")
        let expected = Set([Bylaw].all.map(\.pagePath))

        let pages = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".md") }
        let written = try pages.filter {
            try String(contentsOf: sources.appending(path: $0), encoding: .utf8).hasSuffix(Bylaw.pageNotice + "\n")
        }
        let actual = Set(written.map { "Sources/\($0)" })

        #expect(actual == expected, "Run `just bylaw-docs`")
    }
}
