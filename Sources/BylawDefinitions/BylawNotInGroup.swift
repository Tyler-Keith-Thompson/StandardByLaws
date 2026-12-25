/// A group was asked to leave out a bylaw, or make one advisory, that it doesn't hold.
public struct BylawNotInGroup: Error, Hashable, Sendable {
    /// Creates the error.
    public init() {}
}

extension BylawNotInGroup: CustomStringConvertible {
    /// What went wrong.
    public var description: String { "The group doesn't hold the bylaw to leave out or make advisory" }
}
