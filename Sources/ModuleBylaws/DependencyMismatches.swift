import BylawDefinitions
import Foundation

extension Codebase {
    /// Where `Package.swift` and the imports of its targets disagree: nothing, for a project without one.
    ///
    /// swift-bylaws finds them. What it reports differs in three ways: a dependency on a macro or an
    /// executable is fine, an unused dependency is reported where the manifest declares it, and a target
    /// with no files in the codebase, as every test target is in one of `Sources/**`, is no warning.
    func dependencyMismatches() async throws -> Rule.Findings {
        let requirement = "declare the modules they import, and no others"
        guard let manifest = try await manifestIfPresent() else {
            // Findings without a check would warn that the rule has none.
            return Rule.Findings(violations: Violations(rule: requirement, offenders: [], checkedCount: 0))
        }
        let check = try await checkPackageDependencies()
        let run = Set(manifest.targets.possibleValues.filter(\.isRun).map(\.name))
        let declarations = Codebase(root: root, including: ["Package.swift"], swiftLanguageMode: swiftLanguageMode)

        var offenders = check.undeclared.map(\.offender)
        for dependency in check.unused where !run.contains(dependency.module) {
            offenders.append(dependency.offender(at: try await declarations.location(of: dependency)))
        }
        return Rule.Findings(
            violations: Violations(
                rule: requirement,
                offenders: offenders,
                checkedCount: check.checkedImportCount
            ),
            warnings: try await declarations.warnings(about: check.unresolvedManifestValues)
        )
    }

    private func manifestIfPresent() async throws -> PackageManifest? {
        do {
            return try await packageManifest
        } catch let CodebaseError.unreadable(failures) where failures.allSatisfy(\.isMissingManifest) {
            return nil
        }
    }

    /// The first line of `Package.swift`, in a codebase that holds only that.
    private var start: DeclarationLocation {
        get async throws {
            DeclarationLocation(filePath: try await files.first?.path ?? "Package.swift", line: 1, column: 1)
        }
    }

    /// Where the target lists the dependency, or the manifest's start when its name is no literal there.
    private func location(of dependency: PackageDependencyCheck.UnusedDependency) async throws -> DeclarationLocation {
        let targets = try await syntaxNodes(of: .functionCall).filter { $0.declaresDependencies(of: dependency.target) }
        let names = targets.flatMap(\.descendants).filter { $0.expression?.stringValue == dependency.module }
        return if let name = names.first { name.location } else { try await start }
    }

    /// One warning, however much of the manifest is computed.
    private func warnings(about values: [PackageManifest.UnresolvedValue]) async throws -> [Rule.Warning] {
        guard let value = values.first else { return [] }
        return [Rule.Warning(
            message: "Package.swift computes `\(value.field)`, so this bylaw may have missed some dependencies",
            location: try await start
        )]
    }
}

extension CodebaseError.ReadFailure {
    fileprivate var isMissingManifest: Bool {
        path.hasSuffix("/Package.swift") && !FileManager.default.fileExists(atPath: path)
    }
}

extension PackageManifest.Target {
    /// Whether the targets that depend on this one run it, and so needn't import it.
    fileprivate var isRun: Bool { kind == .macro || kind == .executable }
}

extension SourceNode {
    /// Whether this is the call that declares `target`, and not the package, which may share its name.
    fileprivate func declaresDependencies(of target: String) -> Bool {
        guard let arguments = expression?.arguments else { return false }
        let labels = arguments.map(\.label)
        return labels.contains("dependencies") && !labels.contains("targets")
            && arguments.contains { $0.label == "name" && $0.expression.stringValue == target }
    }
}

extension PackageDependencyCheck.UndeclaredDependency {
    fileprivate var offender: Offender {
        Offender(
            description: "target '\(target)' imports '\(module)' without declaring it",
            name: "\(target) imports \(module)",
            location: importDeclaration.location
        )
    }
}

extension PackageDependencyCheck.UnusedDependency {
    fileprivate func offender(at location: DeclarationLocation) -> Offender {
        Offender(
            description: "target '\(target)' declares '\(module)' without importing it",
            name: "\(target) depends on \(module)",
            location: location
        )
    }
}
