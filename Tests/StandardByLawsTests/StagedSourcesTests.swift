// The usage example passes on an empty codebase too, so this pins that it reads real sources.

import StandardByLaws
import Testing

@Suite("The codebase the README's example checks")
struct StagedSourcesTests {
    @Test("It holds this package's modules, the opt-in ones too", .timeLimit(.minutes(1)))
    func holdsThePackagesModules() async throws {
        let sut = Codebase(root: .automatic(), including: ["Sources/**"])
        let expected = [
            "BylawDefinitions/Bylaw.swift",
            "DependencyInjectionBylaws/InjectionMacro.swift",
            "ModuleBylaws/ModuleBylaws.swift",
            "PublicAPIBylaws/PublicAPIBylaws.swift",
            "SeamBylaws/SeamBylaws.swift",
            "StandardByLaws/StandardByLaws.swift",
            "StateBylaws/StateBylaws.swift",
            "TestBylaws/TestBylaws.swift",
        ]

        let actual = try await sut.files.map(\.path)

        for file in expected {
            #expect(actual.contains { $0.hasSuffix("/Sources/\(file)") }, "\(file) is missing from \(actual)")
        }
    }
}
