@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how public API reads where it is called.
    public static var publicAPI: [Bylaw] { [.labelledFlags, .typedErrors] }
}
