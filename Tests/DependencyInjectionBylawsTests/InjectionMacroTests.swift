import DependencyInjectionBylaws
import Testing

@Suite("InjectionMacro")
struct InjectionMacroTests {
    @Test("Each macro's raw value is its attribute's name in source")
    func attributeNames() {
        let expected = ["Injected", "LazyInjected", "ConstructorInjected"]

        let actual = InjectionMacro.allCases.map(\.rawValue)

        #expect(actual == expected)
    }

    @Test("An attribute that isn't an injection macro is none of them")
    func otherAttribute() {
        #expect(InjectionMacro(rawValue: "Mockable") == nil)
    }
}
