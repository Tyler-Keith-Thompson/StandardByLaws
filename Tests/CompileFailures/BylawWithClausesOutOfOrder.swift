// A failing example before the passing one.
import BylawDefinitions

extension Bylaw {
    static let sample = Bylaw("sample", "Points are values") {
        Because("It is clearer.")
        Precedent("AGENTS.md")
        Fails("A class") { "class Point {} // ← reported" }
        Passes("A struct") { "struct Point {}" }
        Fix("make it a struct")
        Check { codebase in Violations(matching: .named("Point"), in: try await codebase.classes) }
    }
}
