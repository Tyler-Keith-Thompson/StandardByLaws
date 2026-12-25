# A public function names the type of error it throws

A bare `throws` doesn't tell a caller which errors to handle.

## Overview

Reports name this bylaw `typed-errors`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A typed error

```swift
public func load() throws(LoadError) -> User { throw .offline }
```

### A function that passes on what the caller's closure throws

```swift
public func withFile(_ body: (File) throws -> Void) throws { try body(file) }
```

### A signature that something else chose

```swift
extension User: Codable {
    public init(from decoder: any Decoder) throws {}
    public func encode(to encoder: any Encoder) throws {}
}
```

### A method of a type that conforms to a library's protocol, which may require it

```swift
public struct Authenticate: AsyncMiddleware {
    public func respond(to request: Request) async throws -> Response { try await next(request) }
}
```

### A function only its own package calls

```swift
func load() throws -> User { try read() }
```

## Fails

### An untyped error

```swift
public struct Store {
    public init(path: String) throws {} // ← reported
    public func load() async throws -> User { try await read() } // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### A property or subscript

```swift
extension Store { public var user: User { get throws { try read() } } }
```

## How to fix it

Declare the error's type, as in `throws(LoadError)`.

## Precedent

- ProjectTemplate, AGENTS.md: everything that can fail throws a typed error
- Grafluent, SwiftPRNG and ECS: public functions are declared `throws(SomeError)`

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
