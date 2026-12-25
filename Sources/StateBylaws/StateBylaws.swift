@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how a type keeps its state.
    public static var state: [Bylaw] { [.stateInOneValue] }
}
