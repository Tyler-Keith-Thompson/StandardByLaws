# ``StandardByLaws``

Deterministic architecture checks for Swift projects.

## Overview

Generic bylaws, which hold in any Swift project, come with `import StandardByLaws`. A bylaw that can
only be proven through one library's symbols lives in a module of its own that you opt in to.

`import StandardByLaws` imports every module but the opt-in ones. Each module also has its own documentation and can be
imported on its own.

Run the bylaws from a test target. Each one is a test case, and each violation is a test failure at
the line that broke it:

```swift
import StandardByLaws
import Testing

@Suite("Architecture")
struct ArchitectureTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: [Bylaw].generic.rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
```

Pass `root: .automatic()` yourself, as here. It searches upward from the file it's written in, so it
finds your package. The import brings in swift-bylaws too, where `Codebase` and `Rule` come from.

swift-bylaws reads the Swift language mode from `Package.swift`. If yours computes its targets and a rule
says it can't determine the mode, pass `swiftLanguageMode: .v6` to `Codebase` as well.

Each bylaw has a page with the code it reports and the code it leaves alone, such as
<doc:/SeamBylaws/NoSharedSingletons>. The page and the bylaw's tests come from one definition.
<doc:/BylawDefinitions/WritingABylaw> shows how to write one.

### Choose the bylaws

`[Bylaw].generic` holds every bylaw but the opt-in ones, so an update that adds a bylaw runs it too. Each
module also has a smaller group, such as `[Bylaw].seams`. A group is an array, so `+` adds another group or bylaws of your own. `advisory` reports a bylaw's
violations as warnings, which don't fail the run, and `without` leaves a bylaw out:

```swift
@Test("The sources follow the bylaws", arguments: try ([Bylaw].generic + [.asyncCodeUsesAfluent])
    .advisory(.noSharedSingletons)
    .rules(for: codebase))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```

Both throw `BylawNotInGroup` when the group doesn't hold the bylaw. One that is in two of the groups runs
once.

### Check the tests

`[Bylaw].tests` holds the bylaws for tests, which find nothing in `Sources`. Give them a codebase of your
tests:

```swift
static let tests = Codebase(root: .automatic(), including: ["Tests/**"])

@Test("The tests follow the bylaws", arguments: [Bylaw].tests.rules(for: tests))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```

## Topics

### Every generic bylaw

- ``Swift/Array/generic``

### Modules

- ``/SeamBylaws``
- ``/StateBylaws``
- ``/PublicAPIBylaws``
- ``/ModuleBylaws``
- ``/TestBylaws``
- ``/BylawDefinitions``

### Opt-in modules

- ``/DependencyInjectionBylaws``
