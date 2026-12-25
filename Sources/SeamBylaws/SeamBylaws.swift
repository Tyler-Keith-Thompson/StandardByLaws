@_exported public import Bylaws

/// The bylaws for the seams between a type and what it depends on, each a rule to report from a test.
///
/// **Dependencies are injected, not reached through a shared instance** (`no-shared-singletons`)
/// reports a stored `static` property that holds an instance of the class or actor declaring it.
/// Code that reads one reaches past every seam, so a test can't replace it. The property is reported
/// at its name, whatever it is called:
///
/// ```swift
/// final class Client {
///     static let shared = Client()
/// }
/// extension Client {
///     static let live: Client = makeClient()
/// }
/// ```
///
/// A reference type without such a property is left alone, and so are these:
///
/// ```swift
/// public final class Session {}                        // reference semantics are fine
/// struct Point { static let zero = Point() }           // a value type
/// actor Store {
///     private static let fallback = Store()            // no other file can reach it
///     static let logger = Logger(label: "Store")       // an instance of another type
///     static var fresh: Store { Store() }              // computed, so nothing is shared
///     @TaskLocal static var current = Store()       // a test can replace it for a scope
/// }
/// @globalActor actor Work { static let shared = Work() } // the language requires it
/// ```
///
/// A property of a `private` or `fileprivate` type is left alone as a `private` one is. Only the level
/// written on that type counts, not that of a type around it.
///
/// The rule reads source without type checking it. It knows the property holds its own type when the
/// type annotation names that type or `Self`, or the value calls that type's or `Self`'s initializer.
/// It doesn't report:
///
/// - a value of any other form with no annotation, such as `static let shared = makeClient()`;
/// - a type spelled through a typealias or with its module's name;
/// - an extension of a type the codebase doesn't declare. An extension in another file than its type's
///   is reported as long as the codebase holds both.
///
/// Where the codebase declares two types of the same name, an extension in a file with neither is
/// reported only when both are classes or actors. A `private` or `fileprivate` type in another file
/// isn't counted, as the extension can't be of it.
///
/// - Parameter codebase: The sources to check. A rule reads them when it runs, and throws a
///   `RuleError` if it can't read or parse one.
/// - Returns: The rules, in a fixed order.
public func seamBylaws(for codebase: Codebase) -> [Rule] {
    [
        Rule(
            "no-shared-singletons",
            "Dependencies are injected, not reached through a shared instance",
            hint: "take the value as a dependency, behind a protocol, instead of sharing an instance"
        ) {
            let declarations = try await SharedInstances(
                types: codebase.types,
                bindings: codebase.variableBindings
            )
            // Not `properties.violations(matching:)`, which records a warning when the codebase has no
            // properties: that is sound code here, not a sign of a mistyped query.
            Violations(matching: .isSharedInstance(among: declarations), in: try await codebase.properties)
        },
    ]
}

extension Matcher<Property> {
    /// Matches stored static properties that code in other files can reach and that hold an instance
    /// of the class or actor declaring them.
    fileprivate static func isSharedInstance(among declarations: SharedInstances) -> Matcher {
        Matcher("be a shared instance of the type that declares it") { property in
            property.isStatic
                && property.visibility > .fileprivate
                && !property.hasAttribute("TaskLocal")
                && declarations.isInReachableReferenceType(property)
                && declarations.isStored(property)
                && declarations.holdsItsOwnType(property)
        }
    }
}
