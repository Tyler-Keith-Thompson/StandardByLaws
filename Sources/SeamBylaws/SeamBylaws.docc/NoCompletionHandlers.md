# Asynchronous work returns its result

Nothing makes a function call its completion handler, and its caller can't compose or cancel the work.

## Overview

Reports name this bylaw `no-completion-handlers`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### An `async` function

```swift
func load() async throws -> User { try await client.user() }
```

### A closure that isn't a completion

```swift
func onChange(_ action: @escaping (User) -> Void) {}
```

### A method of a type that conforms to a library's protocol, which may require it

```swift
struct Provider: TimelineProvider {
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {}
}
```

## Fails

### A completion handler

```swift
func load(completion: @escaping (Result<User, any Error>) -> Void) {} // ← reported
func save(_ user: User, completionHandler: ((Bool) -> Void)?) {} // ← reported
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A completion handler by another name

```swift
func load(then finish: @escaping (User) -> Void) {}
```

## How to fix it

Make the function `async` and return the result, or return a unit of work.

## Precedent

- ProjectTemplate, AGENTS.md: async work is a pipeline of values

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
