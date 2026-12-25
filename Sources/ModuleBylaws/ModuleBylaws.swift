@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how code is divided into modules.
    public static var modules: [Bylaw] { [.noCatchAllModules, .declaredDependencies] }
}
