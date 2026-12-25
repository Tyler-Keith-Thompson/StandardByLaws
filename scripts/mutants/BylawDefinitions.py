# Planted bugs for BylawDefinitions; run with `just mutate BylawDefinitions`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/BylawDefinitions/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# The order of a definition's clauses is checked by the compiler, so no mutant can plant a bug in it:
# Tests/CompileFailures covers it.
#
# BylawDefinitions.pins.json beside this file names the tests that caught each mutant; `just mutate`
# writes it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["BylawDefinitionsTests"]

B = "Bylaw.swift"
C = "BylawClauses.swift"
D = "BylawBuilder.swift"
E = "BylawExample.swift"
A = "BylawDisagreement.swift"
J = "BylawExampleProject.swift"
P = "BylawPage.swift"
K = "BylawBlankParts.swift"
G = "BylawGroup.swift"
L = "LibraryShapes.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    # What a bylaw keeps of its definition.
    Mutant("reasonlost", B, "clauses.contents.reason", '""'),
    Mutant("precedentslost", B, "clauses.contents.precedents", "[]"),
    Mutant("exampleslost", B, "clauses.contents.examples", "[]"),
    Mutant("fixlost", B, "clauses.contents.fix", '""'),
    Mutant("nextline", B, "DeclarationLocation(filePath: filePath, line: line, column: 1)", "DeclarationLocation(filePath: filePath, line: line + 1, column: 1)"),
    # Which verdict each clause gives its example. `.init`, so no new text matches a later mutant's old.
    Mutant("passesfails", C, "Example(verdict: .passes, title: title, code: code())", ".init(verdict: .fails, title: title, code: code())"),
    Mutant("failspasses", C, "Example(verdict: .fails, title: title, code: code())", ".init(verdict: .passes, title: title, code: code())"),
    Mutant("missespasses", C, "Example(verdict: .misses, title: title, code: code())", ".init(verdict: .passes, title: title, code: code())"),
    # What each step of the builder adds.
    Mutant("becausedropped", D, "Contents(reason: first.text)", "Contents()"),
    Mutant("firstprecedentdropped", D, "accumulated.followed(by: next) { $0.precedents.append(next.text) }", "accumulated.followed(by: next) { _ in }", nth=0),
    Mutant("nextprecedentdropped", D, "accumulated.followed(by: next) { $0.precedents.append(next.text) }", "accumulated.followed(by: next) { _ in }", nth=1),
    Mutant("firstpassesdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=0),
    Mutant("nextpassesdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=1),
    Mutant("firstfailsdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=2),
    Mutant("nextfailsdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=3),
    Mutant("firstmissesdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=4),
    Mutant("nextmissesdropped", D, "accumulated.followed(by: next) { $0.examples.append(next.example) }", "accumulated.followed(by: next) { _ in }", nth=5),
    Mutant("fixafterfailsdropped", D, "accumulated.followed(by: next) { $0.fix = next.text }", "accumulated.followed(by: next) { _ in }", nth=0),
    Mutant("fixaftermissesdropped", D, "accumulated.followed(by: next) { $0.fix = next.text }", "accumulated.followed(by: next) { _ in }", nth=1),
    # Which lines are marked.
    Mutant("othermarker", E, '"// ← reported"', '"// reported"'),
    Mutant("fileblanklinesskipped", E, "false", "true", nth=1),
    Mutant("blanklinesskipped", E, "false", "true", nth=0),
    Mutant("markeranywhere", E, "$0.element.hasSuffix(Self.marker)", "$0.element.contains(Self.marker)"),
    Mutant("linesfromzero", E, "$0.offset + 1", "$0.offset"),
    # The files of an example.
    Mutant("alwaysonefile", E, "headings.first == lines.startIndex", "false"),
    Mutant("headingkept", E, "lines[(heading + 1) ..< end]", "lines[heading ..< end]"),
    Mutant("headingnotcounted", E, "heading + 1", "heading", nth=1),
    Mutant("anycomment", E, 'path.contains(" ") ? nil : String(path)', "String(path)"),
    Mutant("linewithinfile", J, "$0.linesBefore + location.line", "location.line"),
    Mutant("firstfile", J, "$0.path == path", "path.hasSuffix($0.path)"),
    # When an example agrees with the check.
    Mutant("linesignored", A, "expectedLines == reportedLines && marksWhatItShould", "marksWhatItShould"),
    Mutant("markersignored", A, "expectedLines == reportedLines && marksWhatItShould", "expectedLines == reportedLines"),
    Mutant("missesmarked", A, "example.verdict != .fails", "example.verdict == .passes"),
    Mutant("notparsed", A, "do { try await project.codebase.prepare() } catch { throw RuleError(rule: id, cause: .codebase(error)) }", "", mode="stmt"),
    Mutant("linestwice", A, "Set(offenders.map { project.line(of: $0.location) }).sorted()", "offenders.map { project.line(of: $0.location) }"),
    Mutant("fileskept", J, "try? FileManager.default.removeItem(at: directory)", "", mode="stmt"),
    Mutant("vaguedescription", A, r'"fails, so it must mark a line \(Bylaw.Example.marker)"', '"fails"'),
    # The page.
    Mutant("everyexample", P, "$0.verdict == verdict", "true"),
    Mutant("emptysections", P, "!shown.isEmpty", "true"),
    Mutant("wordsnotsplit", P, 'id.rawValue.split(separator: "-")', 'id.rawValue.split(separator: " ")'),
    Mutant("firstsources", P, 'folders.lastIndex(of: "Sources")', 'folders.firstIndex(of: "Sources")'),
    Mutant("lowercase", P, "prefix(1).uppercased()", "String(prefix(1))"),
    Mutant("twofullstops", P, 'hasSuffix(".")', "false"),
    Mutant("shortfence", P, "max(3, longestRun + 1)", "max(3, longestRun)"),
    Mutant("escapedcode", P, "index.isMultiple(of: 2)", "index >= 0"),
    Mutant("htmlkept", P, r'"\\<"', '"<"'),
    Mutant("directivekept", P, r'"\\@"', '"@"'),
    # Groups.
    Mutant("reversedrules", G, "filter { ids.insert($0.id).inserted }", "reversed().filter { _ in true }"),
    Mutant("ruletwice", G, "ids.insert($0.id).inserted", "ids.insert($0.id).inserted || true"),
    Mutant("onlyleftout", G, "$0.id != bylaw.id", "$0.id == bylaw.id"),
    Mutant("alladvisory", G, "$0.id == bylaw.id ? $0.enforced(as: .advisory) : $0", "$0.enforced(as: .advisory)"),
    Mutant("neveradvisory", G, "bylaw.enforcement = enforcement", "", mode="stmt"),
    Mutant("notheld", G, "guard contains(where: { $0.id == bylaw.id }) else { throw BylawNotInGroup() }", "", mode="stmt"),
    Mutant("enforcedrule", B, "enforcement", ".enforced", nth=3),
    # Blank parts.
    Mutant("whitespacekept", K, r"text.allSatisfy(\.isWhitespace)", "text.isEmpty"),
    # The types a library shapes.
    Mutant("extensionsmissed", L, "(declared + refined + extended)", "(declared + refined)"),
    Mutant("declarationsmissed", L, "(declared + refined + extended)", "(refined + extended)"),
    Mutant("refinedmissed", L, "(declared + refined + extended)", "(declared + extended)"),
    Mutant("anyinheritance", L, "!familiar.contains($0.unqualifiedTypeName)", "true"),
    Mutant("protocolsunfamiliar", L, "known + types.map(\\.name) + protocols.map(\\.name)", "types.map(\\.name) + known"),
    Mutant("typesunfamiliar", L, "known + types.map(\\.name)", "known"),
    Mutant("qualifiedextensions", L, "$0.extendedTypeName.unqualifiedTypeName", "$0.extendedTypeName"),
    Mutant("genericskept", L, r"/(\w+)(?:<.*>)?$/", r"/(\w+)$/"),
]
