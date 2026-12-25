# Writing a bylaw

Define a rule of your own, with the examples that test it.

## Overview

Define a bylaw in an extension of ``Bylaw``. This one keeps a project's asynchronous code in one library:

```swift
extension Bylaw {
    static let asyncCodeUsesAfluent = Bylaw(
        "async-code-uses-afluent",
        "Asynchronous code is written with Afluent"
    ) {
        Because("With one way to write asynchronous work, there is one way to retry, cancel and test it.")
        Precedent("AGENTS.md, Seams and composition: async work is a pipeline of values")

        Passes("A file that imports Afluent") {
            "import Afluent"
        }
        Fails("A file that imports Combine") {
            "import Combine // ← reported"
        }

        Fix("write the work as a `DeferredTask`")

        Check { codebase in
            Violations(matching: .named("Combine"), in: try await codebase.imports)
        }
    }
}
```

The clauses come in this order. Leave one out, or move one, and the definition doesn't compile.

| Clause | Says | How many |
|---|---|---|
| ``Bylaw/Because`` | Why the bylaw requires it | One |
| ``Bylaw/Precedent`` | The house rule or code it is taken from | One or more |
| ``Bylaw/Passes`` | Code the check leaves alone | One or more |
| ``Bylaw/Fails`` | Code the check reports | One or more |
| ``Bylaw/Misses`` | Code that breaks the bylaw where the check can't see it | Any number |
| ``Bylaw/Fix`` | What to do about a violation | One |
| ``Bylaw/Check`` | How to find the violations, with swift-bylaws' queries | One |

### Write the examples

Each example is a whole Swift file that has to parse. It doesn't have to compile, so it can leave out
imports and declarations that don't matter to the reader.

In a `Fails` example, end each line the check reports with `// ← reported`. The other examples have no
marked lines.

A bylaw may be about several files, such as a package's manifest and its sources. Start the example with a
comment that holds only the first file's path, and start each other file the same way:

```swift
Fails("A module the manifest doesn't declare") {
    """
    // Package.swift
    // swift-tools-version: 6.2
    import PackageDescription

    let package = Package(name: "App", targets: [.target(name: "Search"), .target(name: "Storage")])

    // Sources/Search/Search.swift
    import Storage // ← reported

    // Sources/Storage/Storage.swift
    public struct Storage {}
    """
}
```

### Test it

``Bylaw/disagreements()`` runs the check on the bylaw's own examples and returns those whose reported
lines differ from the marked ones:

```swift
@Test("The bylaw agrees with its examples")
func examples() async throws {
    #expect(try await Bylaw.asyncCodeUsesAfluent.disagreements().isEmpty)
}
```

### Run it

A group of bylaws is an array. ``Swift/Array/rules(for:)`` gives a rule for each, to report from a test:

```swift
@Test("The sources follow the bylaws", arguments: [Bylaw.asyncCodeUsesAfluent].rules(for: codebase))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```
