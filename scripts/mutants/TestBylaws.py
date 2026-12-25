# Planted bugs for TestBylaws; run with `just mutate TestBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/TestBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# TestBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["TestBylawsTests"]

X = "TestsUseSwiftTesting.swift"
S = "TestsDoNotSleep.swift"
F = "TestFiles.swift"
R = "RandomTestsAreSeeded.swift"
A = "TestsMakeTheirOwnAssertions.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    Mutant("otherxctestid", X, r'"tests-use-swift-testing"', r'"swift-testing"'),
    Mutant("otherxctestname", X, r'"Tests are written with Swift Testing"', r'"No XCTest"'),
    Mutant("shortxctesthint", X, r'"write the test with @Test and #expect"', r'"rewrite it"'),
    Mutant("anyimport", X, r'$0.moduleName == "XCTest"', r'true'),
    Mutant("interfacetoo", X, r'!files.contains($0.location.filePath)', r'true'),
    Mutant("anycall", X, r'calledExpression == "XCUIApplication"', r'true'),
    Mutant("othersleepid", S, r'"tests-do-not-sleep"', r'"no-sleep"'),
    Mutant("othersleepname", S, r'"A test never waits in real time"', r'"No sleeping"'),
    Mutant("shortsleephint", S, r'"advance a clock the test controls, such as a `TestClock`, or await a value the code under test sends"', '"wait less"'),
    Mutant("anyfile", S, r'files.contains($0.location.filePath)', r'true'),
    Mutant("swifttestingmissed", F, r'["Testing", "XCTest"]', r'["XCTest"]'),
    Mutant("xctestmissed", F, r'["Testing", "XCTest"]', r'["Testing", "Nimble"]'),
    Mutant("generictaskmissed", S, r'/Task(?:<.*>)?\.sleep/', r'/Task\.sleep/'),
    Mutant("anyclock", S, r'clock.isRealClock', r'true'),
    Mutant("anysleeper", S, r'String(function.dropLast(".sleep".count)).isRealClock', r'true'),
    Mutant("sleepmissed", S, r'["sleep", "usleep", "nanosleep"]', r'["usleep", "nanosleep"]'),
    Mutant("usleepmissed", S, r'["sleep", "usleep", "nanosleep"]', r'["sleep", "nanosleep"]'),
    Mutant("nanosleepmissed", S, r'["sleep", "usleep", "nanosleep"]', r'["sleep", "usleep"]'),
    Mutant("threadmissed", S, r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/', r'/\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/'),
    Mutant("continuousmissed", S, r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/', r'/Thread|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/'),
    Mutant("suspendingmissed", S, r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/', r'/Thread|\.continuous|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/'),
    Mutant("suspendingclockmissed", S, r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/', r'/Thread|\.continuous|\.suspending|(?:Continuous)Clock(?:\.init)?\(\)/'),
    Mutant("clockinitmissed", S, r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock(?:\.init)?\(\)/', r'/Thread|\.continuous|\.suspending|(?:Continuous|Suspending)Clock\(\)/'),
    Mutant("otherrandomid", R, '"random-tests-are-seeded"', '"seeded"'),
    Mutant("otherrandomname", R, '"A test\'s random values come from a seed"', '"Seed tests"'),
    Mutant("shortrandomhint", R, '"draw from a generator made from a seed the test names, passed as `using:`"', '"use a seed"'),
    Mutant("drawsanywhere", R, "files.contains($0.location.filePath)", "true"),
    Mutant("anyrandom", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/\.random$|\.(?:randomElement|shuffled|shuffle)$/"),
    Mutant("anybool", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/"),
    Mutant("boolmissed", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/\.(?:randomElement|shuffled|shuffle)$/"),
    Mutant("elementmissed", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/(?:^|\.)Bool\.random$|\.(?:shuffled|shuffle)$/"),
    Mutant("shuffledmissed", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffle)$/"),
    Mutant("shufflemissed", R, r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled|shuffle)$/", r"/(?:^|\.)Bool\.random$|\.(?:randomElement|shuffled)$/"),
    Mutant("anylabels", R, 'labels == ["in"]', "true"),
    Mutant("anyfunction", R, 'function.hasSuffix(".random")', "true"),
    Mutant("otherassertionid", A, '"tests-make-their-own-assertions"', '"assertions"'),
    Mutant("otherassertionname", A, '"A test makes its own assertions"', '"No helpers"'),
    Mutant("shortassertionhint", A, '"make the assertion in the test, and let the helper return what it needs"', '"inline it"'),
    Mutant("macrosmissed", A, 'try await codebase.syntaxNodes(of: .macroExpansion)', 'try await codebase.syntaxNodes(of: .codeBlock)'),
    Mutant("issuesmissed", A, 'try await codebase.syntaxNodes(of: .functionCall)', 'try await codebase.syntaxNodes(of: .codeBlock)'),
    Mutant("anynode", A, 'node.isAnAssertion', 'true'),
    Mutant("expectmissed", A, '/#(?:expect|require)\\b|Issue\\.record\\(/', '/#(?:require)\\b|Issue\\.record\\(/'),
    Mutant("requiremissed", A, '/#(?:expect|require)\\b|Issue\\.record\\(/', '/#(?:expect)\\b|Issue\\.record\\(/'),
    Mutant("longermacro", A, '/#(?:expect|require)\\b|Issue\\.record\\(/', '/#(?:expect|require)|Issue\\.record\\(/'),
    Mutant("longerfunction", A, '/#(?:expect|require)\\b|Issue\\.record\\(/', '/#(?:expect|require)\\b|Issue\\.record/'),
    Mutant("sharedchecks", A, '!text.contains("sourceLocation: ")', 'true'),
    Mutant("anyattribute", A, '$0.text.prefixMatch(of: /@(?:Testing\\.)?Test\\b/) != nil', 'true'),
    Mutant("longerattribute", A, '/@(?:Testing\\.)?Test\\b/', '/@(?:Testing\\.)?Test/'),
    Mutant("qualifiedmissed", A, '/@(?:Testing\\.)?Test\\b/', '/@Test\\b/'),
    Mutant("nearestonly", A, "!functions.contains { $0.isATest || $0.isATraitsScope }", "!(nearest.isATest || nearest.isATraitsScope)"),
    Mutant("assertionsintests", A, "$0.isATest", "false"),
    Mutant("traitstoo", A, "$0.isATraitsScope", "false"),
    Mutant("unwrappingtoo", A, 'node.text.hasPrefix("#require") && nearest.returnsAValue', "false"),
    Mutant("anyassertionreturning", A, 'node.text.hasPrefix("#require")', "true"),
    Mutant("anyrequire", A, "nearest.returnsAValue", "true"),
    Mutant("parametersarrow", A, 'signature.components(separatedBy: parameters).last?.contains("->") == true', 'signature.contains("->")'),
    Mutant("bodytoo", A, "String(text.dropLast(body.text.count))", "text"),
]
