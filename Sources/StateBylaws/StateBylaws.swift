@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how code keeps its state.
    public static var state: [Bylaw] { [.stateInOneValue, .noGlobalVariables] }
}
