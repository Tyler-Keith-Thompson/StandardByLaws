# No variable is global

Any code can change a global variable, so no function that reads one can be understood or tested alone.

## Overview

Reports name this bylaw `no-global-variables`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A constant

```swift
enum Limits { static let retries = 3 }
```

### A value set for one task

```swift
enum Request { @TaskLocal static var id: String? }
```

### A computed property

```swift
enum Limits { static var retries: Int { 3 } }
```

### A property whose value a macro supplies

```swift
extension Tag { @Tag static var slow: Self }
```

### A variable that only its own file can change

```swift
enum Console {
    private static var associationKey: UInt8 = 0
    private(set) static var isCapturing = false
}
```

### A script's own variables

```swift
// main.swift
var failures: [String] = []
```

## Fails

### A static variable

```swift
enum Settings {
    static var language = "en" // ← reported
}
```

### A top-level variable

```swift
nonisolated(unsafe) var isRunning = false // ← reported
```

### A variable isolated to an actor, which any code on that actor can still change

```swift
final class Notifications {
    @MainActor static var latest: String? // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A constant that holds an object whose state can change

```swift
final class Cache { var entries: [String: Int] = [:] }
enum Storage { static let cache = Cache() }
```

## How to fix it

Pass the value to the code that needs it, or make it a `@TaskLocal`.

## Precedent

- ProjectTemplate, AGENTS.md: no shared mutable state reached through globals
- Laminar, FlowHandle.swift: a static variable is a `@TaskLocal`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
