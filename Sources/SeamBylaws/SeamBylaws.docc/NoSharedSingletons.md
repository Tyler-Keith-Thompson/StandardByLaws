# Dependencies are injected, not reached through a shared instance

Code that reads a shared instance reaches past every seam, so a test can't replace it.

## Overview

Reports name this bylaw `no-shared-singletons`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A class with reference semantics and no shared instance

```swift
public final class Session {}
```

### A shared value

```swift
struct Point { static let zero = Point() }
```

### An instance no other file can reach

```swift
actor Store { private static let fallback = Store() }
private final class Cache { static let shared = Cache() }
```

### An instance of another type, or a new one each time

```swift
final class Client {
    static let logger = Logger(label: "Client")
    static var fresh: Client { Client() }
}
```

### An instance a test can replace for a scope

```swift
final class Client { @TaskLocal static var current = Client() }
```

### A global actor, whose shared instance the language requires

```swift
@globalActor actor Work { static let shared = Work() }
```

## Fails

### A class that shares an instance of itself

```swift
final class Client {
    static let shared = Client() // ← reported
}
```

### An extension that shares an instance, whatever its name

```swift
actor Store {}
extension Store {
    static let live: Store = makeStore() // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A shared instance whose type a function, a module name or an alias hides

```swift
final class Client {
    static let shared = makeClient()
    static let live: App.Client = makeClient()
    static let other: Service = makeClient()
}
typealias Service = Client
```

### An extension of a type declared outside the codebase

```swift
extension URLSession { static let api = URLSession(configuration: .default) }
```

## How to fix it

Take the value as a dependency, behind a protocol, instead of sharing an instance.

## Precedent

- ProjectTemplate, AGENTS.md: a protocol at every seam

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
