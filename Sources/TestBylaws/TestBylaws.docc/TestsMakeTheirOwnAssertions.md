# A test makes its own assertions

A test that asserts through a helper can't be read alone, and its failure points at the helper.

## Overview

Reports name this bylaw `tests-make-their-own-assertions`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### An assertion in the test

```swift
@Test func sorts() {
    #expect([3, 1, 2].sorted() == [1, 2, 3])
}
```

### A function nested in the test, for the body of a closure

```swift
@Test func sorts() {
    func body() { #expect([2, 1].sorted() == [1, 2]) }
    withContainer { body() }
}
```

### A check written to be shared, whose failure points at the test that calls it

```swift
func checkSorts(_ sort: ([Int]) -> [Int], sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(sort([2, 1]) == [1, 2], sourceLocation: sourceLocation)
}
```

### A helper that unwraps the value it returns

```swift
func makeSettings() throws -> UserDefaults {
    try #require(UserDefaults(suiteName: "tests"))
}
```

### A trait, whose checks run around each test

```swift
struct NoLeaks: TestTrait, TestScoping {
    func provideScope(for test: Test, testCase: Test.Case?, performing body: () async throws -> Void) async throws {
        try await body()
        #expect(liveObjects.isEmpty)
    }
}
```

## Fails

### An assertion in a helper

```swift
func expectSorted(_ values: [Int]) throws {
    let first = try #require(values.first) // ← reported
    #expect(values.min() == first) // ← reported
    if values.count > 9 { Issue.record("Too many values") } // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A helper that prepares a test

```swift
func makeStore() -> Store { Store(items: [1, 2, 3]) }
```

## How to fix it

Make the assertion in the test, and let the helper return what it needs.

## Precedent

- ProjectTemplate, AGENTS.md: each test is self-contained, with no assertion helpers

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
