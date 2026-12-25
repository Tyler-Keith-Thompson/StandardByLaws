@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for code that uses DependencyInjection. `import StandardByLaws` leaves them out.
    public static var dependencyInjection: [Bylaw] { [.noHandResolvedDependencies, .factoriesReturnProtocols] }
}
