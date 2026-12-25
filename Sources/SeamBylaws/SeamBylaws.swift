@_exported public import BylawDefinitions

extension [Bylaw] {
    /// The bylaws for the seams between a type and what it depends on.
    public static var seams: [Bylaw] {
        [.noSharedSingletons, .injectedClocks, .injectedRandomness, .networkAndSettingsBehindASeam, .hiddenImplementations,
         .noCompletionHandlers]
    }
}
