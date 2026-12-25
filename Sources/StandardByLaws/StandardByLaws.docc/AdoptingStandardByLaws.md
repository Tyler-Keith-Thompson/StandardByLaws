# Adopting StandardByLaws

Choose the bylaws a project runs, and start with code that already breaks some.

## Overview

The suite in <doc:StandardByLaws> runs every generic bylaw over your sources. When one fails, its report
gives the line and the fix, and the bylaw's page says why it exists, which code it reports and which it
leaves alone.

### Choose the bylaws

`[Bylaw].generic` holds every bylaw but the opt-in ones, so an update that adds a bylaw runs it too. Each
module also has a smaller group, such as `[Bylaw].seams`. A group is an array, so `+` adds another group
or bylaws of your own. `advisory` reports a bylaw's violations as warnings, which don't fail the run, and
`without` leaves a bylaw out:

```swift
@Test("The sources follow the bylaws", arguments: try ([Bylaw].generic + [.asyncCodeUsesAfluent])
    .advisory(.noSharedSingletons)
    .rules(for: codebase))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```

Both throw `BylawNotInGroup` when the group doesn't hold the bylaw. One that is in two of the groups runs
once.

### Opt in to a library's bylaws

A bylaw that looks for one library's symbols is in a module of its own. If your project uses
[DependencyInjection](https://github.com/Tyler-Keith-Thompson/DependencyInjection), add the
`DependencyInjectionBylaws` product to the test target, import it, and add its group:

```swift
import DependencyInjectionBylaws
import StandardByLaws
import Testing

@Suite("Architecture")
struct ArchitectureTests {
    static let codebase = Codebase(root: .automatic(), including: ["Sources/**"])

    @Test("The sources follow the bylaws", arguments: ([Bylaw].generic + [Bylaw].dependencyInjection).rules(for: codebase))
    func followsBylaw(_ bylaw: Rule) async throws {
        try await bylaw.report()
    }
}
```

### Check the tests

`[Bylaw].tests` holds the bylaws for tests, which find nothing in `Sources`. Give them a codebase of your
tests:

```swift
static let tests = Codebase(root: .automatic(), including: ["Tests/**"])

@Test("The tests follow the bylaws", arguments: [Bylaw].tests.rules(for: tests))
func followsBylaw(_ bylaw: Rule) async throws {
    try await bylaw.report()
}
```

### Accept what is already there

A baseline lists the violations a project accepts, whether they are waiting to be fixed or there on
purpose. They still show in the results but don't fail the run, and a new violation does.

1. Declare an empty baseline in a file of its own in the test target:

   ```swift
   import StandardByLaws

   extension Baseline {
       static let app = Baseline("app", entries: [])
   }
   ```

2. Add `.baseline(.app, mode: .record)` to the suite and run all of it once with `swift test`. The run
   replaces that file with one that lists the violations it found, and fails so that recording can't be
   left on by mistake.
3. Change the trait to `.baseline(.app)`.

Each entry names the bylaw, what it reported and the file:

```swift
Entry(rule: "no-shared-singletons", declaration: "shared", file: "Sources/App/Client.swift"),
```

An entry has no line number, so it survives edits elsewhere in the file. It also accepts anything else the
bylaw reports in that file under the same name, such as a second identical `Task.sleep` call. Once a
violation is fixed, its entry fails the run until you remove it or record again.
