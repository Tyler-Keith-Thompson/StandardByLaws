# ``StandardByLaws``

Deterministic architecture checks for Swift projects.

## Overview

Generic bylaws, which hold in any Swift project, come with `import StandardByLaws`. A bylaw that can
only be proven through one library's symbols lives in a module of its own that you opt in to.

`import StandardByLaws` imports every module but the opt-in ones. Each module also has its own documentation and can be
imported on its own.

```swift
import StandardByLaws

let greeting = try Greeting(name: "Ada").formal().punctuated(with: "!")
print(greeting.text)  // Good day, Ada!
```

## Topics

### Modules

- ``/Greetings``

### Opt-in modules

- ``/DependencyInjectionBylaws``
