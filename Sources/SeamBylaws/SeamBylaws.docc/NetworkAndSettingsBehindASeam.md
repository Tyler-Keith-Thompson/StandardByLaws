# The network and stored settings are reached through a seam

A test of this code would call a real server, or read settings that an earlier run left behind.

## Overview

Reports name this bylaw `network-and-settings-behind-a-seam`. It reports each line marked `// ← reported`. Its tests check every example below.

## Passes

### A default that a caller can replace

```swift
struct Storage {
    let defaults: UserDefaults
    var session = URLSession.shared
    init(defaults: UserDefaults = UserDefaults.standard) { self.defaults = defaults }
}
```

### A type behind a protocol that a test can replace

```swift
protocol HTTPClient { func send(_ request: URLRequest) async throws -> Data }
struct _HTTPClient: HTTPClient {
    func send(_ request: URLRequest) async throws -> Data {
        try await URLSession.shared.data(for: request).0
    }
}
```

### A dependency registered for others to use

```swift
extension Container { static let settings = Factory { UserDefaults.standard } }
```

## Fails

### Reaching for them where they are used

```swift
struct Profile {
    func load(_ url: URL) async throws -> Data {
        try await URLSession.shared.data(from: url).0 // ← reported
    }
    var name: String? { UserDefaults.standard.string(forKey: "name") } // ← reported
}
```

### An initializer that leaves its caller no choice

```swift
struct Client {
    let session: URLSession
    init() { session = URLSession.shared } // ← reported
}
```

### A type whose only protocol comes from elsewhere, which may not be a seam

```swift
struct Badge: View {
    var body: some View { Text(UserDefaults.standard.string(forKey: "name") ?? "") } // ← reported
}
```

## Misses

This code breaks the bylaw, but the check can't see it.

### Leaving out the type's name

```swift
func makeClient() -> Client {
    Client(session: .shared)
}
```

## How to fix it

Take the `URLSession` or `UserDefaults` as a dependency, or use it only in a type behind a protocol.

## Precedent

- ProjectTemplate, AGENTS.md: a protocol at every seam
- DebugDrawer, TweakStorage.swift: storage takes its `UserDefaults`, and defaults to the standard ones

<!-- Written by `just bylaw-docs` from the bylaw's definition. Edit that. -->
