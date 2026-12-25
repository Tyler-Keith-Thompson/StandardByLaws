import BylawDefinitions

extension Codebase {
    /// The paths of the files that import a test library.
    var testFiles: Set<String> {
        get async throws(CodebaseError) {
            Set(try await imports.filter { ["Testing", "XCTest"].contains($0.moduleName) }.map(\.location.filePath))
        }
    }
}
