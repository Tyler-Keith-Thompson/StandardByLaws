# Planted bugs for StateBylaws; run with `just mutate StateBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/StateBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# StateBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["StateBylawsTests"]

S = "StateInOneValue.swift"
P = "PropertyStorage.swift"
G = "NoGlobalVariables.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    Mutant("otherid", S, '"state-in-one-value"', '"one-value"'),
    Mutant("othername", S, '"State is one value, not a flag and an error that can disagree"', '"State is one value"'),
    Mutant("shorthint", S, '"keep the state in an enum with a case for each state, such as loading, loaded and failed"', '"use an enum"'),
    Mutant("flagignored", S, r"state.contains(where: \.isLoadingFlag)", "true"),
    Mutant("errorignored", S, r"state.contains(where: \.isOptionalError)", "true"),
    Mutant("constantstoo", S, "!isConstant", "true"),
    Mutant("staticstoo", S, "!isStatic", "true"),
    Mutant("computedtoo", P, r"accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil", "true"),
    Mutant("observedmissed", P, r"accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil", "false"),
    Mutant("willsetmissed", P, r"/\s*(?:willSet|didSet)\b/", r"/\s*(?:didSet)\b/"),
    Mutant("anyflagname", S, r"name.wholeMatch(of: /is(?:Loading|Fetching|Refreshing)\w*/) != nil", "true"),
    Mutant("fetchingmissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Refreshing)\w*/"),
    Mutant("refreshingmissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Fetching)\w*/"),
    Mutant("longernamemissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Fetching|Refreshing)/"),
    Mutant("anyflagtype", S, '[nil, "Bool"].contains(typeName)', "true"),
    Mutant("annotatedmissed", S, '[nil, "Bool"].contains(typeName)', "typeName == nil"),
    Mutant("inferredmissed", S, '[nil, "Bool"].contains(typeName)', 'typeName == "Bool"'),
    Mutant("requirederrortoo", S, "$0.isOptional", "true"),
    Mutant("anyoptional", S, '$0.name.hasSuffix("Error")', "true"),
    Mutant("otherglobalid", G, '"no-global-variables"', '"no-globals"'),
    Mutant("otherglobalname", G, '"No variable is global"', '"No globals"'),
    Mutant("shortglobalhint", G, '"pass the value to the code that needs it, or make it a `@TaskLocal`"', '"pass it"'),
    Mutant("instancetoo", G, "property.isGlobal", "true"),
    Mutant("globalconstantstoo", G, "!property.isConstant", "true"),
    Mutant("privatetoo", G, "property.visibility > .fileprivate", "true"),
    Mutant("fileprivatetoo", G, "property.visibility > .fileprivate", "property.visibility > .private"),
    Mutant("tasklocaltoo", G, '!property.hasAttribute("TaskLocal")', "true"),
    Mutant("computedglobalstoo", G, "property.isStored", "true"),
    Mutant("privatesettertoo", G, "!property.isSetOnlyInItsFile", "true"),
    Mutant("hiddentypestoo", G, "!hidden.contains(where: property.isDeclared(in:))", "true"),
    Mutant("privatetypesonly", G, "$0.visibility <= .fileprivate", "$0.visibility < .fileprivate"),
    Mutant("toplevelmissed", G, 'location.filePath.split(separator: "/").last != "main.swift"', "false"),
    Mutant("scriptstoo", G, 'location.filePath.split(separator: "/").last != "main.swift"', "true"),
    Mutant("anymainsuffix", G, 'location.filePath.split(separator: "/").last != "main.swift"', '!location.filePath.hasSuffix("main.swift")'),
    Mutant("anyfile", G, "type.location.filePath == location.filePath", "true"),
    Mutant("nestedmissed", G, '"\\(enclosingTypeName).".hasPrefix("\\(type.qualifiedName).")', "enclosingTypeName == type.qualifiedName"),
    Mutant("anyprefix", G, '"\\(enclosingTypeName).".hasPrefix("\\(type.qualifiedName).")', "enclosingTypeName.hasPrefix(type.qualifiedName)"),
    Mutant("macrostoo", G, "property.startsWithAValue", "true"),
    Mutant("optionalmissed", G, "type?.isOptional == true", "false"),
    Mutant("annotatedglobalmissed", G, '(try? tokens.contains { $0.text == "=" }) == true', "false"),
]
