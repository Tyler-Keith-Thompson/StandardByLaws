# Tests are written with Swift Testing

With one test library, there is one way to read, run and tag a test.

## Overview

Reports name this bylaw `tests-use-swift-testing`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A test written with Swift Testing

```swift
import Testing

@Test func addition() { #expect(1 + 1 == 2) }
```

### A user interface test, which only XCTest can run

```swift
import XCTest

final class LaunchTests: XCTestCase {
    func testLaunch() { XCUIApplication().launch() }
}
```

## Fails

### A test written with XCTest

```swift
import XCTest // ← reported

final class AdditionTests: XCTestCase {
    func testAddition() { XCTAssertEqual(1 + 1, 2) }
}
```

## How to fix it

Write the test with \@Test and #expect.

## Precedent

- ProjectTemplate, AGENTS.md: Swift Testing, never XCTest

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
