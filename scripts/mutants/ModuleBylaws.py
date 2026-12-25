# Planted bugs for ModuleBylaws; run with `just mutate ModuleBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/ModuleBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# ModuleBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["ModuleBylawsTests"]

N = "NoCatchAllModules.swift"
D = "DeclaredDependencies.swift"
M = "DependencyMismatches.swift"
O = "OneMainTypePerFile.swift"
Y = "MainTypes.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    Mutant("otherid", N, '"no-catch-all-modules"', '"modules"'),
    Mutant("othername", N, '"A module is named for what it holds"', '"Modules have names"'),
    Mutant("shorthint", N, '"name the module for what it holds, and split it if no one name fits"', '"rename it"'),
    Mutant("wholepath", N, '$0.moduleName', '$0.name'),
    Mutant("commonmissed", N, '"Common"', '"Unnamed"'),
    Mutant("coremissed", N, '"Core"', '"Unnamed"', nth=0),
    Mutant("helpersmissed", N, '"Helpers"', '"Unnamed"'),
    Mutant("utilitiesmissed", N, '"Utilities"', '"Unnamed"', nth=0),
    Mutant("utilsmissed", N, '"Utils"', '"Unnamed"'),
    # Declared dependencies.
    Mutant("dependencyid", D, '"declared-dependencies"', '"dependencies"'),
    Mutant("dependencyname", D, '"A target declares the modules it imports, and no others"', '"Targets declare modules"'),
    Mutant("dependencyhint", D, '"add the module to the target\'s dependencies in Package.swift, or remove the one nothing imports"', '"fix it"'),
    Mutant("undeclaredmissed", M, r"check.undeclared.map(\.offender)", "[Offender]()"),
    Mutant("runtargetsreported", M, "!run.contains(dependency.module)", "true"),
    Mutant("unusedmissed", M, "!run.contains(dependency.module)", "false"),
    Mutant("nomacros", M, "kind == .macro || kind == .executable", "kind == .executable"),
    Mutant("noexecutables", M, "kind == .macro || kind == .executable", "kind == .macro"),
    Mutant("nowarnings", M, "try await declarations.warnings(about: check.unresolvedManifestValues)", "[]"),
    Mutant("missingthrows", M, "!FileManager.default.fileExists(atPath: path)", "false"),
    Mutant("unreadablesilent", M, "!FileManager.default.fileExists(atPath: path)", "true"),
    Mutant("firstname", M, 'labels.contains("dependencies") && !labels.contains("targets")', "true"),
    Mutant("packagesname", M, '!labels.contains("targets")', "true"),
    Mutant("anytarget", M, '$0.label == "name" && $0.expression.stringValue == target', '$0.label == "name"'),
    Mutant("notchecked", M, "check.checkedImportCount", "0"),
    # One main type per file.
    Mutant("otherfileid", O, '"one-main-type-per-file"', '"files"'),
    Mutant("otherfilename", O, '"A file holds one main type, and is named for it"', '"Small files"'),
    Mutant("shortfilehint", O, '"give each type a file of its own, named for it"', '"split it"'),
    Mutant("typesmissed", O, "types.filter { misplaced.contains($0.location) }", "[]"),
    Mutant("protocolsmissed", O, "protocols.filter { misplaced.contains($0.location) }", "[]"),
    Mutant("swifttestingtoo", Y, '["Testing", "XCTest"]', '["XCTest"]'),
    Mutant("xctesttoo", Y, '["Testing", "XCTest"]', '["Testing"]'),
    Mutant("nestedtoo", Y, "$0.enclosingTypeName == nil && $0.visibility > .fileprivate", "$0.visibility > .fileprivate"),
    Mutant("privatetypestoo", Y, "$0.enclosingTypeName == nil && $0.visibility > .fileprivate", "$0.enclosingTypeName == nil"),
    Mutant("privateprotocolstoo", Y, "try await protocols.filter { $0.visibility > .fileprivate }", "try await protocols.filter { _ in true }"),
    Mutant("ownextensionscount", Y, "names[$0.location.filePath]?.contains($0.extendedTypeName) != true", "true"),
    Mutant("extensionsdontcount", Y, "names[$0.location.filePath]?.contains($0.extendedTypeName) != true", "false"),
    Mutant("functionsdontcount", Y, "functions.filter { $0.enclosingTypeName == nil }", "functions.filter { _ in false }"),
    Mutant("methodscount", Y, "functions.filter { $0.enclosingTypeName == nil }", "functions.filter { _ in true }"),
    Mutant("teststoo", Y, "!tests.contains($0.key)", "true"),
    Mutant("alwaysthefirst", Y, "main.first(where: isNamedForIt) ?? main.first", "main.first"),
    Mutant("samenametwice", Y, "$0.name != kept.name", "$0.location != kept.location"),
    Mutant("anyfilename", Y, "[kept]", "[]"),
    Mutant("mixedtoo", Y, "isOnlyTypes && !contains(where: isNamedForIt)", "!contains(where: isNamedForIt)"),
    Mutant("plusfilestoo", Y, '!file.contains("+")', "true"),
    Mutant("maintoo", Y, 'file != "main"', "true"),
    Mutant("anycase", Y, "$0.lowercased() == type.name.lowercased()", "$0 == type.name"),
    Mutant("underscoremissed", Y, '[file, "_\\(file)"]', "[file]"),
    Mutant("unordered", Y, "($0.location.line, $0.location.column) < ($1.location.line, $1.location.column)", "($0.location.line, $0.location.column) > ($1.location.line, $1.location.column)"),
    Mutant("implementationstoo", Y, "protocols.isDisjoint(with: $0.inherited)", "true"),
    Mutant("errorstoo", Y, '$0.inherited.contains("Error")', "false"),
    Mutant("loneerrormissed", Y, "types.count > 1", "true"),
]
