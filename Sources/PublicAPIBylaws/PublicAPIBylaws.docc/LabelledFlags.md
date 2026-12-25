# A call says what its Boolean flag means

In `render(page, true)`, nothing says what is true.

## Overview

Reports name this bylaw `labelled-flags`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A labelled flag

```swift
public func render(_ page: Page, animated: Bool) {}
```

### A Boolean the function's name describes

```swift
public func setEnabled(_ isEnabled: Bool) {}
```

### A function of Booleans

```swift
public func exclusiveOr(_ a: Bool, _ b: Bool) -> Bool { a != b }
```

### A function only its own package calls

```swift
func render(_ page: Page, _ animated: Bool) {}
```

## Fails

### An unlabelled flag after another argument

```swift
public struct Renderer {
    public init(_ size: Size, _ isOpaque: Bool) {} // ← reported
    public func render(_ page: Page, _ animated: Bool) {} // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A subscript

```swift
extension Page { public subscript(_ line: Int, _ isTrimmed: Bool) -> String { text } }
```

## How to fix it

Label the flag, or take an enum whose cases name each behavior.

## Precedent

- Grafluent: options are labelled, as in `closenessCentrality(wfImproved: true)`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
