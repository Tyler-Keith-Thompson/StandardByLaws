import BylawDefinitions

extension Codebase {
    /// Where the types are declared that belong in a file of their own. Tests are left out: a suite keeps
    /// the types it needs beside it.
    var misplacedTypes: Set<DeclarationLocation> {
        get async throws(CodebaseError) {
            let tests = Set(try await imports.filter { ["Testing", "XCTest"].contains($0.moduleName) }.map(\.location.filePath))
            let types = try await types.filter { $0.enclosingTypeName == nil && $0.visibility > .fileprivate }
                .map { MainType(name: $0.name, inherited: $0.allInheritedTypes, isProtocol: false, location: $0.location) }
            let protocols = try await protocols.filter { $0.visibility > .fileprivate }
                .map { MainType(name: $0.name, inherited: [], isProtocol: true, location: $0.location) }
            let names = Dictionary(grouping: types + protocols, by: \.location.filePath).mapValues { Set($0.map(\.name)) }
            // A file that extends a type from another one, or holds free functions, is named for those.
            let mixed = Set(
                try await extensions.filter { names[$0.location.filePath]?.contains($0.extendedTypeName) != true }.map(\.location.filePath)
                    + functions.filter { $0.enclosingTypeName == nil }.map(\.location.filePath)
            )
            return Set(
                Dictionary(grouping: types + protocols, by: \.location.filePath)
                    .filter { !tests.contains($0.key) }
                    .flatMap { path, types in types.misplaced(in: path, isOnlyTypes: !mixed.contains(path)) }
                    .map(\.location)
            )
        }
    }
}

/// A type or protocol at the top level of a file, which other files can use.
private struct MainType {
    let name: String
    let inherited: [String]
    let isProtocol: Bool
    let location: DeclarationLocation
}

extension [MainType] {
    /// The ones that belong in another file than the one at `path`.
    fileprivate func misplaced(in path: String, isOnlyTypes: Bool) -> [MainType] {
        let file = path.split(separator: "/").last?.split(separator: ".").first.map(String.init) ?? ""
        func isNamedForIt(_ type: MainType) -> Bool { [file, "_\(file)"].contains { $0.lowercased() == type.name.lowercased() } }
        let main = mainTypes
        // The type the file is named for stays, wherever in the file it is.
        guard let kept = main.first(where: isNamedForIt) ?? main.first else { return [] }
        let others = main.filter { $0.name != kept.name }
        guard others.isEmpty else { return others }
        return isOnlyTypes && !contains(where: isNamedForIt) && !file.contains("+") && file != "main" ? [kept] : []
    }

    /// The types without the implementations of a protocol beside them, and without one error.
    private var mainTypes: [MainType] {
        let ordered = sorted { ($0.location.line, $0.location.column) < ($1.location.line, $1.location.column) }
        let protocols = Set(filter(\.isProtocol).map(\.name))
        let types = ordered.filter { protocols.isDisjoint(with: $0.inherited) }
        guard types.count > 1, let error = types.firstIndex(where: { $0.inherited.contains("Error") }) else { return types }
        return types.enumerated().filter { $0.offset != error }.map(\.element)
    }
}
