// A definition with no Fix.
import BylawDefinitions

extension Bylaw {
    static let sample = Bylaw("sample", "Points are values") {
        Because("It is clearer.")
        Precedent("AGENTS.md")
        Passes("A struct") { "struct Point {}" }
        Fails("A class") { "class Point {} // ← reported" }
        Check { codebase in Violations(matching: .named("Point"), in: try await codebase.classes) }
    }
}
