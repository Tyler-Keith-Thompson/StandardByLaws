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

    @Test("The sources follow the bylaws", arguments: seamBylaws(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
```

Pass `root: .automatic()` yourself, as here. It searches upward from the file it's written in, so it
finds your package. The import brings in swift-bylaws too, where `Codebase` and `Rule` come from.

## Topics

### Modules

- ``/SeamBylaws``

### Opt-in modules

- ``/DependencyInjectionBylaws``
