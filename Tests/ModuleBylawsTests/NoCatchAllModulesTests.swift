// Hand-worked cases for "A module is named for what it holds". Each test is self-contained: it writes
// its own sources inline and states its own expectations.

import ModuleBylaws
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("No catch-all modules", .timeLimit(.minutes(1)))
struct NoCatchAllModulesTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.noCatchAllModules.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "no-catch-all-modules")
        #expect(sut.name == "A module is named for what it holds")
        #expect(sut.hint == "name the module for what it holds, and split it if no one name fits")
    }

    @Test("An import of a catch-all module is reported, at its line", arguments: [
        "import Common",
        "import Core",
        "import Helpers",
        "import Utilities",
        "import Utils",
        "public import Core",
        "@testable import Core",
        "import struct Core.User",
    ])
    func reported(statement: String) async throws {
        let codebase = Codebase(root: .sources(["Search.swift": "import Foundation\n\(statement)"]))
        let sut = Bylaw.noCatchAllModules.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.map(\.location.line) == [2])
    }

    @Test("An import of any other module is left alone", arguments: [
        "import Foundation",
        "import CoreGraphics",
        "import CurtainCore",
        "import SearchUtilities",
        "import struct Search.Core",
        "import core",
    ])
    func leftAlone(statement: String) async throws {
        let codebase = Codebase(root: .sources(["Search.swift": statement]))
        let sut = Bylaw.noCatchAllModules.rule(for: codebase)

        let actual = try await sut.violations().offenders

        #expect(actual.isEmpty)
    }

    @Test("Of any imports, those of a catch-all module are reported")
    func anyImports() async {
        let catchAll = ["Common", "Core", "Helpers", "Utilities", "Utils"]
        let name = Gen.element(of: catchAll + ["Foundation", "Persistence", "CoreData", "SearchCore"]).map { $0! }
        await propertyCheck(count: 200, input: name.array(of: 0 ... 12)) { names in
            let source = names.map { "import \($0)" }.joined(separator: "\n")
            let expected = names.enumerated().filter { catchAll.contains($0.element) }.map { $0.offset + 1 }
            let codebase = Codebase(root: .sources(["Imports.swift": source]))
            let sut = Bylaw.noCatchAllModules.rule(for: codebase)

            let actual = try await sut.violations().offenders.map(\.location.line)

            #expect(actual == expected)
        }
    }
}
