# State is one value, not a flag and an error that can disagree

A flag and an error can both be set, and then every reader has to guess which one is true.

## Overview

Reports name this bylaw `state-in-one-value`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### An enum with a case for each state

```swift
enum Results {
    case loading
    case loaded([String])
    case failed(any Error)
}
```

### A flag or an error by itself

```swift
struct Spinner { var isLoading = false }
struct Banner { var error: (any Error)? }
```

### A flag and an error computed from one value

```swift
struct Screen {
    var results: Results
    var isLoading: Bool { results.isLoading }
    var error: (any Error)? { results.error }
}
```

## Fails

### A stored flag beside a stored error

```swift
final class SearchModel { // ← reported
    var isLoading = false
    var error: (any Error)?
    var results: [String] = []
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### An error kept as its message

```swift
struct SearchState {
    var isLoading = false
    var errorMessage: String?
}
```

## How to fix it

Keep the state in an enum with a case for each state, such as loading, loaded and failed.

## Precedent

- ProjectTemplate, AGENTS.md: state is an enum of what can be true

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
