import BylawDefinitions

/// What a codebase says about the types its properties are declared in and the values they start with,
/// which a `Property` alone doesn't.
struct SharedInstances: Sendable {
    private let types: [String: [NominalType]]
    private let initialValues: [DeclarationLocation: SourceExpression]

    init(in codebase: Codebase) async throws(CodebaseError) {
        types = Dictionary(grouping: try await codebase.types, by: \.qualifiedName)
        initialValues = Dictionary(
            try await codebase.variableBindings.compactMap { binding in binding.initialValue.map { (binding.location, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// Whether `property` belongs to a class or actor that code in other files can reach and that isn't
    /// a global actor.
    func isInReachableReferenceType(_ property: Property) -> Bool {
        let named = property.enclosingTypeName.flatMap { types[$0] } ?? []
        // Two modules may each declare a type of this name: the one in the property's own file wins.
        let nearby = named.filter { $0.location.filePath == property.location.filePath }
        // A private type in another file can't be the one this property's extension extends.
        let reachable = named.filter { $0.visibility > .fileprivate }
        let candidates = nearby.isEmpty ? reachable : nearby
        return !candidates.isEmpty && candidates.allSatisfy { type in
            (type.isClass || type.isActor) && type.visibility > .fileprivate && !type.hasAttribute("globalActor")
        }
    }

    /// Whether `property` keeps its value: it has no accessors, or only observers.
    func isStored(_ property: Property) -> Bool {
        // `bodySource` is what the accessors' braces hold, and throws when there are none.
        guard let accessors = try? property.bodySource.text else { return true }
        return accessors.prefixMatch(of: .observer) != nil
    }

    /// Whether `property`'s annotation, or the initializer its value calls, names the declaring type.
    func holdsItsOwnType(_ property: Property) -> Bool {
        guard let declaringType = property.enclosingTypeName else { return false }
        if let annotation = property.typeName, annotation.names(declaringType) { return true }
        guard let value = initialValues[property.location]?.text
            .trimmingPrefix(.effects).trimmingSuffix(["!"]) else { return false }
        // The call that is the whole value, not one inside it: `measure(Client())` holds no client.
        return property.calls.contains { call in
            (try? call.source.text).map { $0 == value } == true && call.calledExpression.names(declaringType)
        }
    }
}

extension String {
    /// Whether this type, or this initializer, as written, is `declaringType`, a qualified name such as
    /// `Shop.Client`: `Self`, `Client`, `Shop.Client?`, `Client<Item>` and `Client.init` all are.
    fileprivate func names(_ declaringType: String) -> Bool {
        var written = replacing(/<.*>/, with: "").split(separator: ".").map { $0.trimmingSuffix(["?", "!"]) }
        if written.last == "init" { written.removeLast() }
        guard !written.isEmpty else { return false }
        let declared = declaringType.split(separator: ".")
        return written == ["Self"] || written == declared.suffix(written.count)
    }
}

extension Substring {
    fileprivate func trimmingSuffix(_ characters: Set<Character>) -> Substring {
        self[..<(lastIndex { !characters.contains($0) }.map(index(after:)) ?? startIndex)]
    }
}

extension RegexComponent where Self == Regex<Substring> {
    /// The `try`, `await` and `unsafe` before an expression.
    fileprivate static var effects: Regex<Substring> { /(?:(?:try[!?]?|await|unsafe)\s+)*/ }

    /// The start of an accessor block that observes a stored property.
    fileprivate static var observer: Regex<Substring> { /\s*(?:willSet|didSet)\b/ }
}
