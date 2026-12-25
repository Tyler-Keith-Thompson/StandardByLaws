# ``DependencyInjectionBylaws``

Bylaws for code that uses DependencyInjection.

## Overview

`[Bylaw].dependencyInjection` holds them all. Each has a page with the code it reports and the code it
leaves alone. A project that uses
[DependencyInjection](https://github.com/Tyler-Keith-Thompson/DependencyInjection) opts in by importing
this module as well as StandardByLaws, and adding the group to the ones it runs:

```swift
[Bylaw].generic + [Bylaw].dependencyInjection
```

## Topics

### Bylaws

- <doc:NoHandResolvedDependencies>
- <doc:FactoriesReturnProtocols>

### The library's macros

- ``InjectionMacro``
