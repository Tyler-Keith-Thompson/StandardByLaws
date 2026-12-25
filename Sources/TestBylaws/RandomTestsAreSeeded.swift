public import BylawDefinitions

extension Bylaw {
    /// Reports a test that draws from the system's random numbers, which no seed can repeat.
    ///
    /// <doc:RandomTestsAreSeeded> shows what that covers.
    public static let randomTestsAreSeeded = Bylaw(
        "random-tests-are-seeded",
        "A test's random values come from a seed"
    ) {
        Because("When a test fails on values it drew at random, only their seed can bring the failure back.")
        Precedent("ProjectTemplate, AGENTS.md: randomized tests are seeded so a failure reproduces from its seed alone")

        Passes("Drawing from a seeded generator") {
            """
            import Testing

            @Test(arguments: [1, 2, 3] as [UInt64]) func sorts(seed: UInt64) {
                var generator = Xoshiro256StarStar(seed: seed)
                let count = Int.random(in: 0 ..< 9, using: &generator)
                let values = Array(0 ..< count).shuffled(using: &generator)
                #expect(values.sorted() == Array(0 ..< count))
            }
            """
        }
        Passes("The code under test making a random value") {
            """
            import Testing

            @Test func keysDiffer() { #expect(APIKey.random() != APIKey.random()) }
            """
        }
        Passes("A random value outside the tests") {
            "func roll() -> Int { Int.random(in: 1 ... 6) }"
        }

        Fails("Drawing without a generator") {
            """
            import Testing

            @Test func sorts() {
                let count = Int.random(in: 0 ..< 9) // ← reported
                let isReversed = Bool.random() // ← reported
                let first = names.randomElement() // ← reported
                for name in names.shuffled() {} // ← reported
            }
            """
        }

        Misses("Naming the system's generator") {
            """
            import Testing

            @Test func sorts() {
                var generator = SystemRandomNumberGenerator()
                let count = Int.random(in: 0 ..< 9, using: &generator)
            }
            """
        }

        Fix("draw from a generator made from a seed the test names, passed as `using:`")

        Check { codebase in
            let tests = try await codebase.testFiles
            // `codebase.calls` leaves out the ones in a type declared inside a function.
            Violations(matching: .drawWithoutASeed(in: tests), in: try await codebase.expressions)
        }
    }
}

extension Matcher<SourceExpression> {
    /// Matches calls in `files` to the standard library's random functions that name no generator.
    fileprivate static func drawWithoutASeed(in files: Set<String>) -> Matcher {
        Matcher("draw a random value without a seed") { files.contains($0.location.filePath) && $0.drawsWithoutAGenerator }
    }
}

extension SourceExpression {
    fileprivate var drawsWithoutAGenerator: Bool {
        guard let function = calledExpression?.text, let labels = arguments?.map(\.label) else { return false }
        // `random()` is any type's to declare, so only `Bool`'s is known to be the standard library's.
        if labels.isEmpty { return function.firstMatch(of: /(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/) != nil }
        return labels == ["in"] && function.hasSuffix(".random")
    }
}
