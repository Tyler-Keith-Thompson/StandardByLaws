# StandardByLaws

StandardByLaws is a set of deterministic architecture checks for Swift projects, inspired by
[swift-bylaws](https://github.com/theblixguy/swift-bylaws). Its bylaws check that code is declarative,
composable and readable, and that it uses dependency injection. They follow the patterns set in
ProjectTemplate and in libraries like [Afluent](https://github.com/Tyler-Keith-Thompson/Afluent).

Most bylaws are generic and work in any Swift project. Those that can only prove something by looking
for a particular library's symbols are in separate modules you opt in to.

The bylaws themselves are still to come: the package is a skeleton so far.

[Documentation](https://tyler-keith-thompson.github.io/StandardByLaws/documentation/)

## Installation

StandardByLaws requires Swift 6.4 and supports macOS 15, iOS 18, tvOS 18, watchOS 11 and visionOS 2
or later.

```swift
dependencies: [
    .package(url: "https://github.com/Tyler-Keith-Thompson/StandardByLaws", from: "0.0.1"),
],
```

Then add a product to your target, either the umbrella or individual modules:

```swift
.target(name: "MyApp", dependencies: [
    .product(name: "StandardByLaws", package: "StandardByLaws"),
    // or, for example:
    // .product(name: "Greetings", package: "StandardByLaws"),
]),
```

## Usage

Every example here is a test in `Tests/StandardByLawsTests`, so it cannot drift from the code.

```swift
import StandardByLaws

let greeting = try Greeting(name: "Ada").formal().punctuated(with: "!")
print(greeting.text)  // Good day, Ada!
```

## Modules

| Module | Holds |
|---|---|
| `Greetings` | `Greeting`: a greeting composed from a name and modifiers, a placeholder until the first bylaws |
| `DependencyInjectionBylaws` | Opt-in, not part of `import StandardByLaws`: bylaws for code that uses [DependencyInjection](https://github.com/Tyler-Keith-Thompson/DependencyInjection), starting with the names of its injection macros |

## Development

Bazel is the development build; SwiftPM is the published package. Both are generated from
`scripts/modules.py`.

| Command | Does |
|---|---|
| `just test` | Build and run every test |
| `just verify` | The tests under Bazel and under SwiftPM |
| `just modules` | Regenerate `Package.swift` and every `BUILD.bazel` |
| `just docs` | The DocC site into `.build/docs` |
| `just generate` | An Xcode project from the Bazel graph, in `xcode/` |

`AGENTS.md` describes the layout, the workflow and the house rules; `docs/agents/` holds its
step-by-step how-tos.

## License

Apache 2.0. See `LICENSE`.
