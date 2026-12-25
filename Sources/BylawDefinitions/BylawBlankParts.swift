extension Bylaw {
    /// The parts of the definition that are blank, by clause: none, for a sound definition.
    package var blankParts: [String] {
        let parts = [("id", id.rawValue), ("requirement", requirement), ("Because", reason), ("Fix", fix)]
            + precedents.map { ("Precedent", $0) }
            + examples.flatMap { [("title of a \($0.verdict) example", $0.title), ("code of \"\($0.title)\"", $0.code)] }
        return parts.filter { _, text in text.allSatisfy(\.isWhitespace) }.map { name, _ in name }
    }
}
