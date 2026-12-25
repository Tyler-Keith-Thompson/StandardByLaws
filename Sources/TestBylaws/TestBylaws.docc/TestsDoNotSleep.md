# A test never waits in real time

A real wait makes every run slower, and the test still fails on a machine slower than the wait allows.

## Overview

Reports name this bylaw `tests-do-not-sleep`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Sleeping on a clock the test controls

```swift
import Testing

@Test func waits() async throws {
    let clock = TestClock()
    async let first: Void = clock.sleep(for: .seconds(1))
    async let second: Void = Task.sleep(for: .seconds(1), clock: clock)
    await clock.advance(by: .seconds(1))
    try await (first, second)
}
```

### A sleep outside the tests

```swift
func retry() async throws { try await Task.sleep(for: .seconds(1)) }
```

## Fails

### Waiting in real time

```swift
import Testing

@Test func saves() async throws {
    try await Task.sleep(for: .seconds(1)) // ← reported
    try await ContinuousClock().sleep(for: .seconds(1)) // ← reported
    Thread.sleep(forTimeInterval: 1) // ← reported
    usleep(1_000) // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A real clock with a name of its own

```swift
import Testing

@Test func saves() async throws {
    let clock = ContinuousClock()
    try await clock.sleep(for: .seconds(1))
}
```

## How to fix it

Advance a clock the test controls, such as a `TestClock`, or await a value the code under test sends.

## Precedent

- ProjectTemplate, AGENTS.md: never sleep to let something happen; advance a `TestClock`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
