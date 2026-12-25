# Writing a bylaw

Define a rule of your own, with the examples that test it.

## Overview

Define a bylaw in an extension of ``Bylaw``. This one keeps a project's tests in one library:

```swift
extension Bylaw {
    static let testsUseSwiftTesting = Bylaw(
        "tests-use-swift-testing",
        "Tests are written with Swift Testing"
    ) {
        Because("With one test library, there is one way to read, run and tag a test.")
        Precedent("AGENTS.md, Tests: Swift Testing, never XCTest")

        Passes("A file that imports Swift Testing") {
            "import Testing"
        }
        Fails("A file that imports XCTest") {
            "import XCTest // ← reported"
        }

        Fix("write the test with @Test and #expect")

        Check { codebase in
            Violations(matching: .named("XCTest"), in: try await codebase.imports)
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

### Test it

``Bylaw/disagreements()`` runs the check on the bylaw's own examples and returns those whose reported
lines differ from the marked ones:

```swift
@Test("The bylaw agrees with its examples")
func examples() async throws {
    #expect(try await Bylaw.testsUseSwiftTesting.disagreements().isEmpty)
}
```

### Run it

A group of bylaws is an array. ``Swift/Array/rules(for:)`` gives a rule for each, to report from a test:

```swift
@Test("The tests follow the bylaws", arguments: [Bylaw.testsUseSwiftTesting].rules(for: codebase))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```
