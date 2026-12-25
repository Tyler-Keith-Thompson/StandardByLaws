# Code that waits or tells the time takes its clock as a dependency

With a clock passed in, a test moves time forward itself instead of waiting for it.

## Overview

Reports name this bylaw `injected-clocks`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Waiting on a clock that was passed in

```swift
struct Poller {
    let clock: any Clock<Duration>
    func wait() async throws { try await clock.sleep(for: .seconds(1)) }
    func pause() async throws { try await Task.sleep(for: .seconds(1), clock: clock) }
}
```

### A default clock that a caller can replace

```swift
struct Timer { var clock: any Clock<Duration> = ContinuousClock() }
func poll(clock: some Clock<Duration> = ContinuousClock()) {}
```

### A new clock passed on to the code that uses it

```swift
let pollerClock = Factory { AnyClock(ContinuousClock()) }
```

### Timing how long real work takes

```swift
let duration = ContinuousClock().measure { render() }
```

## Fails

### Sleeping without a clock

```swift
func retry() async throws {
    try await Task.sleep(for: .seconds(1)) // ← reported
}
```

### Making the clock where it is used

```swift
func poll() async throws {
    let clock = ContinuousClock() // ← reported
    let start = ContinuousClock.now // ← reported
    try await SuspendingClock().sleep(for: .seconds(1)) // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### Time read another way

```swift
let start = Date()
let uptime = DispatchTime.now()
```

## How to fix it

Take a clock as a dependency, such as `any Clock<Duration>`, and wait or tell the time with it.

## Precedent

- ProjectTemplate, AGENTS.md: time is a dependency
- Afluent: `delay` and `timeout` take a clock

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
