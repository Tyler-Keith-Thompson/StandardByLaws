@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for how code is divided into modules and files.
    public static var modules: [Bylaw] { [.noCatchAllModules, .declaredDependencies, .oneMainTypePerFile] }
}
