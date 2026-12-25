# A target declares the modules it imports, and no others

The manifest is where a reader sees which module depends on which. It misleads when an import isn't in it, or when nothing uses what is.

## Overview

Reports name this bylaw `declared-dependencies`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A target that declares what it imports

```swift
// Package.swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(name: "App", targets: [
    .target(name: "Search", dependencies: ["Storage"]),
    .target(name: "Storage"),
])

// Sources/Search/Search.swift
import Foundation
import Storage

// Sources/Storage/Storage.swift
public struct Storage {}
```

### A macro or a tool, which its target runs and doesn't import

```swift
// Package.swift
// swift-tools-version: 6.2
import CompilerPluginSupport
import PackageDescription

let package = Package(name: "App", targets: [
    .target(name: "Routes", dependencies: ["RoutesMacros"]),
    .macro(name: "RoutesMacros"),
    .testTarget(name: "ToolTests", dependencies: ["Tool"]),
    .executableTarget(name: "Tool"),
])

// Sources/Routes/Routes.swift
@freestanding(expression) public macro route() = #externalMacro(module: "RoutesMacros", type: "Route")

// Sources/RoutesMacros/Route.swift
struct Route {}

// Sources/Tool/main.swift
print("Hello")

// Tests/ToolTests/ToolTests.swift
import Testing
```

## Fails

### An import the manifest doesn't declare, and a dependency nothing imports

```swift
// Package.swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(name: "App", targets: [
    .target(name: "Search", dependencies: [
        "Logs", // ← reported
    ]),
    .target(name: "Logs"),
    .target(name: "Storage"),
])

// Sources/Search/Search.swift
import Storage // ← reported

// Sources/Logs/Logs.swift
public struct Logs {}

// Sources/Storage/Storage.swift
public struct Storage {}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A module of another package, which the manifest doesn't name

```swift
// Package.swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(name: "App", targets: [.target(name: "Search")])

// Sources/Search/Search.swift
import Algorithms
```

## How to fix it

Add the module to the target's dependencies in Package.swift, or remove the one nothing imports.

## Precedent

- ProjectTemplate, AGENTS.md: a module depends only on layers below it
- ProjectTemplate, scripts/modules.py: the module graph is written down in one place

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
