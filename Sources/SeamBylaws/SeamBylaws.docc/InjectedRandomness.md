# Code that draws random values takes its generator as a dependency

With a generator passed in, a test chooses the values, and a run can be repeated from its seed.

## Overview

Reports name this bylaw `injected-randomness`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Drawing from a generator that was passed in

```swift
func roll(using generator: inout some RandomNumberGenerator) -> Int {
    Int.random(in: 1 ... 6, using: &generator)
}
```

### A random default that a caller can replace

```swift
struct Sampler { var threshold = Double.random(in: 0 ... 1) }
func sample(threshold: Double = .random(in: 0 ... 1)) {}
```

### A draw behind a protocol that a test can replace

```swift
protocol Jitter { func fraction() -> Double }
struct _Jitter: Jitter {
    func fraction() -> Double { Double.random(in: 0 ... 1) }
}
```

### A new seed, from a type's whole range

```swift
func start() { run(seed: UInt64.random(in: 0 ... .max)) }
```

### A secret, which names the system's generator because no one may repeat it

```swift
func makeToken() -> UInt64 {
    var generator = SystemRandomNumberGenerator()
    return UInt64.random(in: 1 ... 999_999, using: &generator)
}
```

## Fails

### Drawing where the value is used

```swift
func attack() {
    let damage = Int.random(in: 1 ... 6) // ← reported
    let isCritical = Bool.random() // ← reported
    let taunt = taunts.randomElement() // ← reported
    for enemy in enemies.shuffled() {} // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### Randomness from another library

```swift
func roll() -> UInt32 { arc4random_uniform(6) }
```

## How to fix it

Draw with `using:` from a generator that was passed in, or from a `SystemRandomNumberGenerator` when no one may repeat the value.

## Precedent

- Afluent, BackoffJitter.swift: jitter takes a generator, and defaults to the system's
- Traffluent, Tracker.swift: sampling takes a seed, and defaults to a random one

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
