# A module is named for what it holds

Anything fits in a module called `Utilities`, so everything ends up there and every module depends on it.

## Overview

Reports name this bylaw `no-catch-all-modules`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### Modules named for their job

```swift
import Persistence
import SearchService
```

### A name that says whose core it is

```swift
import CurtainCore
```

## Fails

### Modules whose names fit any code

```swift
import Common // ← reported
import Core // ← reported
import Helpers // ← reported
import Utilities // ← reported
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A catch-all module that nothing imports

```swift
// Sources/Utilities/Strings.swift
```

## How to fix it

Name the module for what it holds, and split it if no one name fits.

## Precedent

- ProjectTemplate, AGENTS.md: no catch-all modules ("Core", "Utilities")

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
