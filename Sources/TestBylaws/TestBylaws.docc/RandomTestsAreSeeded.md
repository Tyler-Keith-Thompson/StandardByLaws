# A test's random values come from a seed

When a test fails on values it drew at random, only their seed can bring the failure back.

## Overview

Reports name this bylaw `random-tests-are-seeded`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Drawing from a seeded generator

```swift
import Testing

@Test(arguments: [1, 2, 3] as [UInt64]) func sorts(seed: UInt64) {
    var generator = Xoshiro256StarStar(seed: seed)
    let count = Int.random(in: 0 ..< 9, using: &generator)
    let values = Array(0 ..< count).shuffled(using: &generator)
    #expect(values.sorted() == Array(0 ..< count))
}
```

### The code under test making a random value

```swift
import Testing

@Test func keysDiffer() { #expect(APIKey.random() != APIKey.random()) }
```

### A random value outside the tests

```swift
func roll() -> Int { Int.random(in: 1 ... 6) }
```

## Fails

### Drawing without a generator

```swift
import Testing

@Test func sorts() {
    let count = Int.random(in: 0 ..< 9) // ← reported
    let isReversed = Bool.random() // ← reported
    let first = names.randomElement() // ← reported
    for name in names.shuffled() {} // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### Naming the system's generator

```swift
import Testing

@Test func sorts() {
    var generator = SystemRandomNumberGenerator()
    let count = Int.random(in: 0 ..< 9, using: &generator)
}
```

## How to fix it

Draw from a generator made from a seed the test names, passed as `using:`.

## Precedent

- ProjectTemplate, AGENTS.md: randomized tests are seeded so a failure reproduces from its seed alone

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
