public import BylawDefinitions

extension Bylaw {
    /// Reports a type that stores a loading flag beside an optional error.
    ///
    /// <doc:StateInOneValue> shows what that covers.
    public static let stateInOneValue = Bylaw(
        "state-in-one-value",
        "State is one value, not a flag and an error that can disagree"
    ) {
        Because("A flag and an error can both be set, and then every reader has to guess which one is true.")
        Precedent("ProjectTemplate, AGENTS.md: state is an enum of what can be true")

        Passes("An enum with a case for each state") {
            """
            enum Results {
                case loading
                case loaded([String])
                case failed(any Error)
            }
            """
        }
        Passes("A flag or an error by itself") {
            """
            struct Spinner { var isLoading = false }
            struct Banner { var error: (any Error)? }
            """
        }
        Passes("A flag and an error computed from one value") {
            """
            struct Screen {
                var results: Results
                var isLoading: Bool { results.isLoading }
                var error: (any Error)? { results.error }
            }
            """
        }

        Fails("A stored flag beside a stored error") {
            """
            final class SearchModel { // ← reported
                var isLoading = false
                var error: (any Error)?
                var results: [String] = []
            }
            """
        }

        Misses("An error kept as its message") {
            """
            struct SearchState {
                var isLoading = false
                var errorMessage: String?
            }
            """
        }

        Fix("keep the state in an enum with a case for each state, such as loading, loaded and failed")

        Check { codebase in
            Violations(matching: .storesAFlagBesideAnError, in: try await codebase.types)
        }
    }
}

extension Matcher<NominalType> {
    /// Matches types that store both a loading flag and an optional error.
    fileprivate static var storesAFlagBesideAnError: Matcher {
        Matcher("store a loading flag beside an error") { type in
            let state = type.properties.filter(\.isStoredState)
            return state.contains(where: \.isLoadingFlag) && state.contains(where: \.isOptionalError)
        }
    }
}

extension Property {
    /// Whether each value of the type keeps a value here that can change.
    fileprivate var isStoredState: Bool { !isConstant && !isStatic && isStored }

    /// Whether the property has no accessors, or only observers. SeamBylaws' `SharedInstances` asks the
    /// same: a few lines repeated cost less than one module of bylaws depending on another.
    private var isStored: Bool {
        // `bodySource` is what the accessors' braces hold, and throws when there are none.
        guard let accessors = try? bodySource.text else { return true }
        return accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil
    }

    fileprivate var isLoadingFlag: Bool {
        // `var isLoading = false` has no annotation to read.
        name.wholeMatch(of: /is(?:Loading|Fetching|Refreshing)\w*/) != nil && [nil, "Bool"].contains(typeName)
    }

    fileprivate var isOptionalError: Bool {
        type.map { $0.isOptional && $0.name.hasSuffix("Error") } ?? false
    }
}
