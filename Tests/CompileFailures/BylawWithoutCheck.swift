// A definition with no Check.
import BylawDefinitions

extension Bylaw {
    static let sample = Bylaw("sample", "Points are values") {
        Because("It is clearer.")
        Precedent("AGENTS.md")
        Passes("A struct") { "struct Point {}" }
        Fails("A class") { "class Point {} // ← reported" }
        Fix("make it a struct")
    }
}
