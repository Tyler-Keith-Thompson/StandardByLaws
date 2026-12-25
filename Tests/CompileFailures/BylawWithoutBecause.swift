// A definition with no Because.
import BylawDefinitions

extension Bylaw {
    static let sample = Bylaw("sample", "Points are values") {
        Precedent("AGENTS.md")
        Passes("A struct") { "struct Point {}" }
        Fails("A class") { "class Point {} // ← reported" }
        Fix("make it a struct")
        Check { codebase in Violations(matching: .named("Point"), in: try await codebase.classes) }
    }
}
