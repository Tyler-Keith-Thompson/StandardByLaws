# A file holds one main type, and is named for it

A second type in `User.swift` is one that nobody finds by its file's name.

## Overview

Reports name this bylaw `one-main-type-per-file`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A protocol beside its implementation

```swift
// SearchService.swift
protocol SearchService {}
struct _SearchService: SearchService {}
```

### A type with the smaller ones it needs

```swift
// User.swift
struct User { enum Role {} }
struct InvalidUser: Error {}
private struct Record {}
```

### An extension

```swift
// User+Search.swift
extension User {}
```

## Fails

### Two main types

```swift
// User.swift
struct User {}
struct Account {} // ← reported
```

### A type in a file named for another

```swift
// User.swift
struct Account {} // ← reported
```

## How to fix it

Give each type a file of its own, named for it.

## Precedent

- ProjectTemplate, AGENTS.md: small files, one main type each

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
