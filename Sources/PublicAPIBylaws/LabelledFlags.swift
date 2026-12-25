public import BylawDefinitions

extension Bylaw {
    /// Reports a public function or initializer that takes an unlabelled `Bool` after another argument.
    ///
    /// <doc:LabelledFlags> shows what that covers.
    public static let labelledFlags = Bylaw(
        "labelled-flags",
        "A call says what its Boolean flag means"
    ) {
        Because("In `render(page, true)`, nothing says what is true.")
        Precedent("Grafluent: options are labelled, as in `closenessCentrality(wfImproved: true)`")

        Passes("A labelled flag") {
            "public func render(_ page: Page, animated: Bool) {}"
        }
        Passes("A Boolean the function's name describes") {
            "public func setEnabled(_ isEnabled: Bool) {}"
        }
        Passes("A function of Booleans") {
            "public func exclusiveOr(_ a: Bool, _ b: Bool) -> Bool { a != b }"
        }
        Passes("A function only its own package calls") {
            "func render(_ page: Page, _ animated: Bool) {}"
        }

        Fails("An unlabelled flag after another argument") {
            """
            public struct Renderer {
                public init(_ size: Size, _ isOpaque: Bool) {} // ← reported
                public func render(_ page: Page, _ animated: Bool) {} // ← reported
            }
            """
        }

        Misses("A subscript") {
            "extension Page { public subscript(_ line: Int, _ isTrimmed: Bool) -> String { text } }"
        }

        Fix("label the flag, or take an enum whose cases name each behavior")

        Check { codebase in
            let flagged: Matcher<Function> = .takesAnUnlabelledFlag
            // `codebase.functions` leaves out the ones protocols require.
            let required = try await codebase.protocols.flatMap(\.requiredFunctions)
            Violations(matching: flagged, in: try await codebase.functions)
            Violations(matching: .takesAnUnlabelledFlag, in: try await codebase.initializers)
            Violations(rule: "label flags", offenders: required.filter { flagged($0) }, checkedCount: required.count)
        }
    }
}

extension Matcher<Function> {
    fileprivate static var takesAnUnlabelledFlag: Matcher {
        // An override's labels are its superclass's to choose.
        Matcher("take an unlabelled flag") { $0.visibility >= .public && !$0.isOverride && $0.parameters.hideAFlag }
    }
}

extension Matcher<Initializer> {
    fileprivate static var takesAnUnlabelledFlag: Matcher {
        Matcher("take an unlabelled flag") { $0.visibility >= .public && $0.parameters.hideAFlag }
    }
}

extension [Parameter] {
    /// Whether a `Bool` without a label follows an argument of another type. One that comes first is what
    /// the function is about, as in `setEnabled(true)`.
    fileprivate var hideAFlag: Bool {
        first?.typeName != "Bool" && contains { $0.label == nil && $0.typeName == "Bool" }
    }
}
