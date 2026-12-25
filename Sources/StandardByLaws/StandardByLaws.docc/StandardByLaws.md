# ``StandardByLaws``

Deterministic architecture checks for Swift projects.

## Overview

Generic bylaws, which hold in any Swift project, come with `import StandardByLaws`. A bylaw that can
only be proven through one library's symbols lives in a module of its own that you opt in to.

`import StandardByLaws` imports every module but the opt-in ones. Each module also has its own
documentation and can be imported on its own.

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

<doc:AdoptingStandardByLaws> covers choosing bylaws, opting in to a library's, checking your tests, and
accepting violations that are already there.

## Topics

### Essentials

- <doc:AdoptingStandardByLaws>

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
