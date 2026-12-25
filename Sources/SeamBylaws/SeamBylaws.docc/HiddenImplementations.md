# Callers see a protocol, and not the type that implements it

Code that can name the implementation can depend on it, and then nothing else can take its place.

## Overview

Reports name this bylaw `hidden-implementations`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### An implementation only its own package can name

```swift
public protocol Search {}
struct _Search: Search {}
package struct LiveSearch: Search {}
```

### A public choice among several, with a name of its own

```swift
public protocol Cache {}
public struct WeakCache: Cache {}
```

### A default, which a public default argument needs to name

```swift
public protocol Retrying {}
public struct DefaultRetrying: Retrying {}
```

## Fails

### A public implementation, named after its protocol

```swift
public protocol Search {}
public struct _Search: Search {} // ← reported
public struct LiveSearch: Search {} // ← reported
public struct SearchImpl: Search {} // ← reported
```

## Misses

This code breaks the bylaw, but the check can't see it.

### An implementation named another way

```swift
public protocol Search {}
public struct NetworkSearch: Search {}
```

## How to fix it

Make the type internal, and give callers the protocol.

## Precedent

- ProjectTemplate, AGENTS.md: a production conformer is internal and named `_SearchService`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
