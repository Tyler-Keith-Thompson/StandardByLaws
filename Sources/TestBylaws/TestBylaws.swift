@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how tests are written. Run them over a codebase that includes the tests.
    public static var tests: [Bylaw] {
        [.testsUseSwiftTesting, .testsDoNotSleep, .randomTestsAreSeeded, .testsMakeTheirOwnAssertions]
    }
}
