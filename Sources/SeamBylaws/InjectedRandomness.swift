public import BylawDefinitions

extension Bylaw {
    /// Reports a function that draws random values without naming the generator they come from.
    ///
    /// <doc:InjectedRandomness> shows what that covers. A generator or a seed that a caller can replace is
    /// a dependency being supplied, so it passes.
    public static let injectedRandomness = Bylaw(
        "injected-randomness",
        "Code that draws random values takes its generator as a dependency"
    ) {
        Because("With a generator passed in, a test chooses the values, and a run can be repeated from its seed.")
        Precedent("Afluent, BackoffJitter.swift: jitter takes a generator, and defaults to the system's")
        Precedent("Traffluent, Tracker.swift: sampling takes a seed, and defaults to a random one")

        Passes("Drawing from a generator that was passed in") {
            """
            func roll(using generator: inout some RandomNumberGenerator) -> Int {
                Int.random(in: 1 ... 6, using: &generator)
            }
            """
        }
        Passes("A random default that a caller can replace") {
            """
            struct Sampler { var threshold = Double.random(in: 0 ... 1) }
            func sample(threshold: Double = .random(in: 0 ... 1)) {}
            """
        }
        Passes("A draw behind a protocol that a test can replace") {
            """
            protocol Jitter { func fraction() -> Double }
            struct _Jitter: Jitter {
                func fraction() -> Double { Double.random(in: 0 ... 1) }
            }
            """
        }
        Passes("A new seed, from a type's whole range") {
            "func start() { run(seed: UInt64.random(in: 0 ... .max)) }"
        }
        Passes("A secret, which names the system's generator because no one may repeat it") {
            """
            func makeToken() -> UInt64 {
                var generator = SystemRandomNumberGenerator()
                return UInt64.random(in: 1 ... 999_999, using: &generator)
            }
            """
        }

        Fails("Drawing where the value is used") {
            """
            func attack() {
                let damage = Int.random(in: 1 ... 6) // ← reported
                let isCritical = Bool.random() // ← reported
                let taunt = taunts.randomElement() // ← reported
                for enemy in enemies.shuffled() {} // ← reported
            }
            """
        }

        Misses("Randomness from another library") {
            "func roll() -> UInt32 { arc4random_uniform(6) }"
        }

        Fix("draw with `using:` from a generator that was passed in, or from a `SystemRandomNumberGenerator` when no one may repeat the value")

        Check { codebase in
            let protocols = Set(try await codebase.protocols.map(\.name))
            let conformers = try await codebase.types.filter { !protocols.isDisjoint(with: $0.allInheritedTypes) }
            // TestBylaws' `random-tests-are-seeded` covers these.
            let tests = try await codebase.imports.filter { ["Testing", "XCTest"].contains($0.moduleName) }
            Violations(
                matching: .drawsItsOwnValue(outside: Set(conformers.map(\.name)), and: Set(tests.map(\.location.filePath))),
                in: try await codebase.syntaxNodes(of: .functionCall)
            )
        }
    }
}

extension Matcher<SourceNode> {
    /// Matches draws in the body of a function or computed property that name no generator, outside the
    /// types called `conformers` and the files at `tests`.
    fileprivate static func drawsItsOwnValue(outside conformers: Set<String>, and tests: Set<String>) -> Matcher {
        Matcher("draw a random value without a generator") { call in
            call.expression?.drawsWithoutAGenerator == true
                && !tests.contains(call.location.filePath)
                && call.isInABody
                && !call.isSupplied
                && conformers.isDisjoint(with: call.enclosingTypes)
        }
    }
}

extension SourceExpression {
    /// Whether this calls one of the standard library's random functions, without a generator and not for
    /// a seed. TestBylaws' `RandomTestsAreSeeded` has a similar pattern: a few lines repeated cost less
    /// than one module of bylaws depending on another.
    fileprivate var drawsWithoutAGenerator: Bool {
        guard let function = calledExpression?.text, let arguments else { return false }
        // `random()` is any type's to declare, so only `Bool`'s is known to be the standard library's.
        if arguments.isEmpty { return function.firstMatch(of: /(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/) != nil }
        return arguments.map(\.label) == ["in"] && function.hasSuffix(".random") && !arguments[0].expression.text.isAWholeRange
    }
}

extension String {
    /// Whether this is all of an integer type, such as `.min ... .max` or `0 ... UInt64.max`.
    fileprivate var isAWholeRange: Bool { wholeMatch(of: /(?:\w*\.min|0)\s*\.\.\.\s*\(?\w*\.max\)?/) != nil }
}

extension SourceNode {
    /// Whether this runs each time a function or a computed property does, and not to give a property its
    /// first value.
    fileprivate var isInABody: Bool {
        ancestors.contains { $0.kind == .codeBlock || $0.isComputedProperty }
    }

    private var isComputedProperty: Bool {
        kind == .variableDeclaration && text.prefixMatch(of: /[^={]*\{/) != nil
    }

    /// Whether this is in a default argument or a `Factory`, which a caller or a test can replace.
    fileprivate var isSupplied: Bool {
        ancestors.contains { $0.kind == .functionParameter || $0.expression?.calledExpression?.text == "Factory" }
    }

    fileprivate var enclosingTypes: [String] {
        ancestors.filter { [.structDeclaration, .classDeclaration, .actorDeclaration, .enumDeclaration, .extensionDeclaration].contains($0.kind) }
            .compactMap { $0.text.firstMatch(of: /\b(?:struct|class|actor|enum|extension)\s+(?:\w+\.)*(\w+)/).map { String($0.1) } }
    }
}
