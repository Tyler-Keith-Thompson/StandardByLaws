// The DocC page a definition renders to, and where it goes.

import BylawDefinitions
import Testing

@Suite("Bylaw pages")
struct BylawPageTests {
    @Test("A page shows the requirement, the reason, the id, every example, the fix and the precedents")
    func page() {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md: value types")
            Bylaw.Precedent("Afluent")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Passes("An enum") { "enum Point {}" }
            Bylaw.Fails("A class") { "class Point {\n} // ← reported" }
            Bylaw.Misses("A typealias") { "typealias Point = Box" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }
        let expected = """
        # Points are values

        Shared points move under their readers.

        ## Overview

        Reports name this bylaw `points-are-values`. It reports each line marked `// ← reported`. Its tests check every example below.

        ## Passes

        ### A struct

        ```swift
        struct Point {}
        ```

        ### An enum

        ```swift
        enum Point {}
        ```

        ## Fails

        ### A class

        ```swift
        class Point {
        } // ← reported
        ```

        ## Misses

        This code breaks the bylaw, but the check can't see it.

        ### A typealias

        ```swift
        typealias Point = Box
        ```

        ## How to fix it

        Make it a struct.

        ## Precedent

        - AGENTS.md: value types
        - Afluent

        <!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->

        """

        #expect(sut.page == expected)
    }

    @Test("A page of a bylaw that misses nothing has no section for it, and a fix that ends in a full stop keeps one")
    func pageWithoutMisses() {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("Make it a struct.")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        #expect(!sut.page.contains("## Misses"))
        #expect(sut.page.contains("\n\nMake it a struct.\n\n"))
    }

    @Test("A page escapes what DocC would read as HTML or a directive, except in code")
    func pageEscapesProse() {
        let sut = Bylaw("clients-are-injected", "A Factory<Client> is injected") {
            Bylaw.Because("A Factory<Client> is a seam, and `Factory<Client>` is its type.")
            Bylaw.Precedent("@Injected in Afluent")
            Bylaw.Passes("An @Injected client") { "@Injected var client: Box<Client>" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("@Injected holds the client")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = sut.page

        #expect(actual.hasPrefix("# A Factory\\<Client> is injected\n"))
        #expect(actual.contains("\nA Factory\\<Client> is a seam, and `Factory<Client>` is its type.\n"))
        #expect(actual.contains("\n- \\@Injected in Afluent\n"))
        #expect(actual.contains("\n### An \\@Injected client\n\n```swift\n@Injected var client: Box<Client>\n```\n"))
        #expect(actual.contains("\n\\@Injected holds the client.\n"))
    }

    @Test("A page fences code with more backticks than the code has in a row")
    func pageFencesBackticks() {
        let sut = Bylaw("points-are-values", "Points are values") {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("Markdown in a comment") { "/*\n```\nPoint()\n```\n*/" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        let actual = sut.page

        #expect(actual.contains("\n\n````swift\n/*\n```\nPoint()\n```\n*/\n````\n\n"))
        #expect(actual.contains("\n\n```swift\nclass Point {} // ← reported\n```\n\n"))
    }

    @Test("A page is named after the id, in the catalog of the module that defines the bylaw", arguments: [
        ("Sources/Shapes/Points.swift", "points-are-values", "Sources/Shapes/Shapes.docc/PointsAreValues.md"),
        ("/Users/me/Sources/App/Sources/Shapes/Values/Points.swift", "points", "Sources/Shapes/Shapes.docc/Points.md"),
        ("/checkout/Sources/Shapes/Points.swift", "noURLs-here", "Sources/Shapes/Shapes.docc/NoURLsHere.md"),
    ] as [(String, String, String)])
    func pagePath(filePath: String, id: String, expected: String) {
        let sut = Bylaw(Rule.ID(id), "Points are values", filePath: filePath) {
            Bylaw.Because("Shared points move under their readers.")
            Bylaw.Precedent("AGENTS.md")
            Bylaw.Passes("A struct") { "struct Point {}" }
            Bylaw.Fails("A class") { "class Point {} // ← reported" }
            Bylaw.Fix("make it a struct")
            Bylaw.Check { codebase in try await Violations(matching: .named("Point"), in: codebase.classes) }
        }

        #expect(sut.pagePath == expected)
    }
}
