# A type holds a dependency with an injection macro, never one it resolved by hand

The macro says what a type depends on and when it resolves, in the one place a reader looks.

## Overview

Reports name this bylaw `no-hand-resolved-dependencies`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Dependencies held with the macros

```swift
struct Poller {
    @ConstructorInjected(Container.clock) private var clock: AnyClock<Duration>
    @Injected(Container.client, Self.configuration) private var client: any Client
    private static var configuration: Configuration { Container.configuration() }
}
```

### A dependency used where it is resolved

```swift
func start() async throws {
    let server = try Container.server()
    try await server.run()
}
```

## Fails

### Storing what a factory returned

```swift
final class Poller {
    private let clock = Container.clock() // ← reported
    private let client: any Client

    init() {
        client = Container.client() // ← reported
    }
}
```

### Resolving a default argument

```swift
struct Poller {
    init(clock: AnyClock<Duration> = Container.clock()) {} // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### Passing it straight to the type that keeps it

```swift
let plugin = HistoryPlugin(store: Container.historyStore())
```

## How to fix it

Hold it with a macro, such as `@ConstructorInjected(Container.clock) var clock: AnyClock<Duration>`.

## Precedent

- DependencyInjection: `@Injected`, `@LazyInjected` and `@ConstructorInjected`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
