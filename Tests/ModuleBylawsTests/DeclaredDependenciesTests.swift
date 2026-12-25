// Hand-worked cases for "A target declares the modules it imports, and no others". swift-bylaws reads
// Package.swift from the disk, so each test writes a package to a directory of its own.

import Foundation
import ModuleBylaws
import PropertyBased
import StandardByLawsTestSupport
import Testing

@Suite("Declared dependencies", .timeLimit(.minutes(1)))
struct DeclaredDependenciesTests {
    @Test("The rule carries its id, its name and a hint with the fix")
    func description() {
        let sut = Bylaw.declaredDependencies.rule(for: Codebase(root: .sources([:])))

        #expect(sut.id == "declared-dependencies")
        #expect(sut.name == "A target declares the modules it imports, and no others")
        #expect(sut.hint == "add the module to the target's dependencies in Package.swift, or remove the one nothing imports")
    }

    @Test("An undeclared import is reported at the import, and an unused dependency at its line in the manifest")
    func reported() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = [
            "Package.swift": """
            // swift-tools-version: 6.2
            import PackageDescription

            let package = Package(name: "Search", dependencies: [], targets: [
                .target(name: "Logs"),
                .target(name: "Storage"),
                .target(name: "Index", dependencies: ["Logs"]),
                .target(name: "Search", dependencies: [
                    .target(name: "Logs"),
                ]),
            ])
            """,
            "Sources/Search/Search.swift": "import Foundation\nimport Storage",
            "Sources/Index/Index.swift": "import Logs",
            "Sources/Logs/Logs.swift": "",
            "Sources/Storage/Storage.swift": "",
        ]
        for (path, code) in files {
            let file = directory.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try code.write(to: file, atomically: true, encoding: .utf8)
        }
        let codebase = Codebase(root: .directory(directory.path), including: ["Sources/**"])
        let sut = Bylaw.declaredDependencies.rule(for: codebase)

        let actual = try await sut.findings()

        #expect(actual.violations.offenders.map(\.description) == [
            "target 'Search' imports 'Storage' without declaring it",
            "target 'Search' declares 'Logs' without importing it",
        ])
        #expect(actual.violations.offenders.map(\.name) == ["Search imports Storage", "Search depends on Logs"])
        #expect(actual.violations.offenders.map(\.location.fileName) == ["Search.swift", "Package.swift"])
        #expect(actual.violations.offenders.map(\.location.line) == [2, 9])
        #expect(actual.violations.checkedCount == 3)
        #expect(actual.warnings.isEmpty)
    }

    @Test("A dependency on a macro or an executable is left alone, and one on a library is reported", arguments: [
        ("macro", 0), ("executableTarget", 0), ("target", 1),
    ])
    func dependencyKinds(kind: String, expectedCount: Int) async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = [
            "Package.swift": """
            // swift-tools-version: 6.2
            import CompilerPluginSupport
            import PackageDescription

            let package = Package(name: "App", targets: [
                .target(name: "Search", dependencies: ["Tool"]),
                .\(kind)(name: "Tool"),
            ])
            """,
            "Sources/Search/Search.swift": "",
            "Sources/Tool/Tool.swift": "",
        ]
        for (path, code) in files {
            let file = directory.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try code.write(to: file, atomically: true, encoding: .utf8)
        }
        let sut = Bylaw.declaredDependencies.rule(for: Codebase(root: .directory(directory.path)))

        let actual = try await sut.violations().offenders

        #expect(actual.count == expectedCount)
    }

    @Test("A test target outside the codebase gives no warning")
    func targetOutsideTheCodebase() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = [
            "Package.swift": """
            // swift-tools-version: 6.2
            import PackageDescription

            let package = Package(name: "App", targets: [
                .target(name: "Search"),
                .testTarget(name: "SearchTests", dependencies: ["Search"]),
            ])
            """,
            "Sources/Search/Search.swift": "",
            "Tests/SearchTests/SearchTests.swift": "",
        ]
        for (path, code) in files {
            let file = directory.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try code.write(to: file, atomically: true, encoding: .utf8)
        }
        let codebase = Codebase(root: .directory(directory.path), including: ["Sources/**"])
        let sut = Bylaw.declaredDependencies.rule(for: codebase)

        let actual = try await sut.findings()

        #expect(actual.violations.offenders.isEmpty)
        #expect(actual.warnings.isEmpty)
    }

    @Test("A project with no Package.swift has no violation, no warning and no error")
    func noManifest() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try "import Storage".write(to: directory.appending(path: "Search.swift"), atomically: true, encoding: .utf8)
        let sut = Bylaw.declaredDependencies.rule(for: Codebase(root: .directory(directory.path)))

        let actual = try await sut.findings()

        #expect(actual.violations.offenders.isEmpty)
        #expect(actual.warnings.isEmpty)
    }

    @Test("A manifest that is there and can't be read throws RuleError")
    func unreadableManifest() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        // A directory by that name exists, and isn't readable as a file.
        try FileManager.default.createDirectory(at: directory.appending(path: "Package.swift"), withIntermediateDirectories: true)
        let sut = Bylaw.declaredDependencies.rule(for: Codebase(root: .directory(directory.path)))

        await #expect(throws: RuleError.self) { try await sut.findings() }
    }

    @Test("A manifest that computes its targets gives one warning, on its first line")
    func computedManifest() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files = [
            "Package.swift": """
            // swift-tools-version: 6.2
            import PackageDescription

            let names = ["Search", "Storage"]
            let package = Package(name: "App", targets: names.map { .target(name: $0) } + names.map { .testTarget(name: $0 + "Tests") })
            """,
            "Sources/Search/Search.swift": "import Storage",
        ]
        for (path, code) in files {
            let file = directory.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try code.write(to: file, atomically: true, encoding: .utf8)
        }
        // swift-bylaws can't tell the language mode from a manifest it can't read whole.
        let codebase = Codebase(root: .directory(directory.path), swiftLanguageMode: .v6)
        let sut = Bylaw.declaredDependencies.rule(for: codebase)

        let actual = try await sut.findings()

        #expect(actual.violations.offenders.isEmpty)
        #expect(actual.warnings.map(\.message) == [
            "Package.swift computes `targets`, so this bylaw may have missed some dependencies",
        ])
        #expect(actual.warnings.map(\.location.fileName) == ["Package.swift"])
        #expect(actual.warnings.map(\.location.line) == [1])
    }

    @Test("Of any declared and imported modules, those in only one of the two are reported")
    func anyDependencies() async {
        let modules = ["A", "B", "C", "D"]
        let subset = Gen.element(of: modules).map { $0! }.array(of: 0 ... 4)
        await propertyCheck(count: 25, input: subset, subset) { declared, imported in
            let declared = Set(declared).sorted()
            let imported = Set(imported).sorted()
            let expected = Set(imported).subtracting(declared).map { "App imports \($0)" }
                + Set(declared).subtracting(imported).map { "App depends on \($0)" }
            let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            let targets = modules.map { "    .target(name: \"\($0)\")," }.joined(separator: "\n")
            var files = [
                "Package.swift": """
                // swift-tools-version: 6.2
                import PackageDescription

                let package = Package(name: "App", targets: [
                \(targets)
                    .target(name: "App", dependencies: \(declared)),
                ])
                """,
                "Sources/App/App.swift": imported.map { "import \($0)" }.joined(separator: "\n"),
            ]
            for module in modules { files["Sources/\(module)/\(module).swift"] = "" }
            for (path, code) in files {
                let file = directory.appending(path: path)
                try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try code.write(to: file, atomically: true, encoding: .utf8)
            }
            let sut = Bylaw.declaredDependencies.rule(for: Codebase(root: .directory(directory.path)))

            let actual = try await sut.violations().offenders.compactMap(\.name)

            #expect(actual.sorted() == expected.sorted())
        }
    }
}
