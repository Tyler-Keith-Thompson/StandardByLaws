# A factory returns the protocol, not the type that implements it

Only what the factory returns can be registered in its place, so a mock doesn't fit an implementation.

## Overview

Reports name this bylaw `factories-return-protocols`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### An implementation returned as its protocol

```swift
extension Container {
    static let search = Factory { _Search() as any Search }
    static let store: SyncFactory<any Store> = Factory { _Store() }
    static let cache = Factory { () -> any Cache in _Cache() }
}
```

### A type with no protocol to return

```swift
extension Container {
    static let clock = Factory { AnyClock(ContinuousClock()) }
    static let logger = Factory { Logger(label: "Search") }
}
```

## Fails

### An implementation returned as itself

```swift
protocol Store {}
struct DiskStore: Store {}

extension Container {
    static let search = Factory { _Search() } // ← reported
    static let store = Factory(scope: .cached) { DiskStore() } // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### An implementation made before the closure's last line

```swift
extension Container {
    static let search = Factory {
        let search = _Search()
        return search
    }
}
```

## How to fix it

Return it as the protocol, such as `Factory { _Search() as any Search }`.

## Precedent

- ProjectTemplate, AGENTS.md: a `Factory` on `Container` returns the conformer as the protocol

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
