// A definition with every clause, each once.
import BylawDefinitions

extension Bylaw {
    static let sample = Bylaw("sample", "Points are values") {
        Because("It is clearer.")
        Precedent("AGENTS.md")
        Passes("A struct") { "struct Point {}" }
        Fails("A class") { "class Point {} // ← reported" }
        Fix("make it a struct")
        Check { codebase in Violations(matching: .named("Point"), in: try await codebase.classes) }
    }
}
