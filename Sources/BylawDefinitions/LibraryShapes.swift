import Bylaws

extension Codebase {
    /// The names of the types and protocols that inherit from one the codebase doesn't declare. That
    /// library may be what gave their functions a signature, and the source can't show which ones.
    package var typesALibraryShapes: Set<String> {
        get async throws(CodebaseError) {
            let types = try await types
            let protocols = try await protocols
            // The standard library's own, which require no function that a bylaw would report.
            let known = ["Sendable", "Equatable", "Hashable", "Comparable", "Identifiable", "CaseIterable", "RawRepresentable",
                         "CustomStringConvertible", "CustomDebugStringConvertible", "Error", "Codable", "Encodable", "Decodable",
                         "Copyable", "Escapable"]
            let familiar = Set(known + types.map(\.name) + protocols.map(\.name))
            let declared = types.map { (name: $0.name, inherited: $0.allInheritedTypes) }
            let refined = protocols.map { (name: $0.name, inherited: $0.allInheritedTypes) }
            let extended = try await extensions.map { (name: $0.extendedTypeName.unqualifiedTypeName, inherited: $0.allInheritedTypes) }
            return Set((declared + refined + extended).filter { type in
                type.inherited.contains { !familiar.contains($0.unqualifiedTypeName) }
            }.map(\.name))
        }
    }
}

extension String {
    /// The last name in a type as written: `Message` in `SwiftProtobuf.Message`, `Sendable` in `@unchecked Sendable`.
    package var unqualifiedTypeName: String { firstMatch(of: /(\w+)(?:<.*>)?$/).map { String($0.1) } ?? self }
}
