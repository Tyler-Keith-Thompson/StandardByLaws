import BylawDefinitions

extension Property {
    /// Whether the property has no accessors, or only observers. SeamBylaws' `SharedInstances` asks the
    /// same: a few lines repeated cost less than one module of bylaws depending on another.
    var isStored: Bool {
        // `bodySource` is what the accessors' braces hold, and throws when there are none.
        guard let accessors = try? bodySource.text else { return true }
        return accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil
    }
}
