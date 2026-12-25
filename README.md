# StandardByLaws

StandardByLaws is a set of deterministic architecture checks for Swift projects, inspired by
[swift-bylaws](https://github.com/theblixguy/swift-bylaws). Its bylaws check that code is declarative,
composable and readable, and that it uses dependency injection. They follow the patterns set in
ProjectTemplate and in libraries like [Afluent](https://github.com/Tyler-Keith-Thompson/Afluent).

Most bylaws are generic and work in any Swift project. Those that can only prove something by looking
for a particular library's symbols are in separate modules you opt in to.

[Documentation](https://tyler-keith-thompson.github.io/StandardByLaws/documentation/)

## Installation

StandardByLaws requires Swift 6.4 and supports macOS 15 and iOS 18 or later.

```swift
dependencies: [
    .package(url: "https://github.com/Tyler-Keith-Thompson/StandardByLaws", from: "0.0.1"),
],
```

Then add a product to a test target, either the umbrella or individual modules:

```swift
.testTarget(name: "ArchitectureTests", dependencies: [
    .product(name: "StandardByLaws", package: "StandardByLaws"),
    // or, for example:
    // .product(name: "SeamBylaws", package: "StandardByLaws"),
]),
```

## Usage

This suite checks everything under your package's `Sources`. Each bylaw is a test case, and each
violation is a test failure at the line that broke it.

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
finds your package.

`[Bylaw].generic` holds every bylaw but the opt-in ones, so an update that adds a bylaw runs it too. To
choose, name the groups in the table below.
[Adopting StandardByLaws](https://tyler-keith-thompson.github.io/StandardByLaws/documentation/standardbylaws/adoptingstandardbylaws)
covers leaving bylaws out, opting in to a library's, and starting with code that already breaks some.

The example is also a test in `Tests/StandardByLawsTests`, where it checks this package.

Each bylaw is one short definition: what it requires, code that passes, code that fails, and the check.
[Writing a bylaw](https://tyler-keith-thompson.github.io/StandardByLaws/documentation/bylawdefinitions/writingabylaw)
shows how to define your own.

## Modules

| Module | Holds |
|---|---|
| `BylawDefinitions` | `Bylaw`: the language each bylaw is defined in, whose examples are its tests and its documentation |
| `SeamBylaws` | `[Bylaw].seams`: bylaws for the seams between a type and what it depends on, starting with "Dependencies are injected, not reached through a shared instance" |
| `StateBylaws` | `[Bylaw].state`: bylaws for how code keeps its state, starting with "State is one value, not a flag and an error that can disagree" |
| `PublicAPIBylaws` | `[Bylaw].publicAPI`: bylaws for how public API reads where it is called, starting with "A call says what its Boolean flag means" |
| `ModuleBylaws` | `[Bylaw].modules`: bylaws for how code is divided into modules and files, starting with "A module is named for what it holds" |
| `TestBylaws` | `[Bylaw].tests`: bylaws for how tests are written, starting with "Tests are written with Swift Testing". Run them over a codebase that includes `Tests/**` |
| `DependencyInjectionBylaws` | Opt-in, not part of `import StandardByLaws`. `[Bylaw].dependencyInjection`: bylaws for code that uses [DependencyInjection](https://github.com/Tyler-Keith-Thompson/DependencyInjection), starting with "A type holds a dependency with an injection macro, never one it resolved by hand" |

## Development

Bazel is the development build; SwiftPM is the published package. Both are generated from
`scripts/modules.py`.

| Command | Does |
|---|---|
| `just test` | Build and run every test |
| `just verify` | The tests under Bazel and under SwiftPM |
| `just modules` | Regenerate `Package.swift` and every `BUILD.bazel` |
| `just bylaw-docs` | Rewrite each bylaw's documentation page from its definition |
| `just docs` | The DocC site into `.build/docs` |
| `just generate` | An Xcode project from the Bazel graph, in `xcode/` |

`AGENTS.md` describes the layout, the workflow and the house rules; `docs/agents/` holds its
step-by-step how-tos.

## License

Apache 2.0. See `LICENSE`.
