/// A DependencyInjection macro that holds a dependency in a stored property.
///
/// The raw value is the attribute's name as it appears in source, without the `@`.
public enum InjectionMacro: String, CaseIterable, Hashable, Sendable {
    /// Resolves the dependency on every access.
    case injected = "Injected"
    /// Resolves the dependency on first access.
    case lazyInjected = "LazyInjected"
    /// Resolves the dependency when the type that holds it is initialized.
    case constructorInjected = "ConstructorInjected"
}
