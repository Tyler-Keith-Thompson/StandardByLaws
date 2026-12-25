import BylawDefinitions

extension Codebase {
    /// The names of the codebase's protocols and of the types that conform to them, which a test can
    /// put another conformer in place of.
    var typesATestCanReplace: Set<String> {
        get async throws(CodebaseError) {
            let protocols = Set(try await protocols.map(\.name))
            let conformers = try await types.filter { !protocols.isDisjoint(with: $0.allInheritedTypes) }
            return protocols.union(conformers.map(\.name))
        }
    }

    /// The paths of the files that import a test library. TestBylaws asks the same: a few lines repeated
    /// cost less than one module of bylaws depending on another.
    var testFiles: Set<String> {
        get async throws(CodebaseError) {
            Set(try await imports.filter { ["Testing", "XCTest"].contains($0.moduleName) }.map(\.location.filePath))
        }
    }
}

extension SourceNode {
    /// Whether this runs each time a function or a computed property does, and not to give a property its
    /// first value.
    var isInABody: Bool {
        ancestors.contains { $0.kind == .codeBlock || $0.isComputedProperty }
    }

    private var isComputedProperty: Bool {
        kind == .variableDeclaration && text.prefixMatch(of: /[^={]*\{/) != nil
    }

    /// Whether this is in a default argument or a `Factory`, which a caller or a test can replace.
    var isSupplied: Bool {
        ancestors.contains { $0.kind == .functionParameter || $0.expression?.calledExpression?.text == "Factory" }
    }

    var enclosingTypes: [String] {
        ancestors.filter { [.structDeclaration, .classDeclaration, .actorDeclaration, .enumDeclaration, .extensionDeclaration].contains($0.kind) }
            .compactMap { $0.text.firstMatch(of: /\b(?:struct|class|actor|enum|extension)\s+(?:\w+\.)*(\w+)/).map { String($0.1) } }
    }
}
