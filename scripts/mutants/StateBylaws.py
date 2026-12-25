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
    Mutant("computedtoo", S, r"accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil", "true"),
    Mutant("observedmissed", S, r"accessors.prefixMatch(of: /\s*(?:willSet|didSet)\b/) != nil", "false"),
    Mutant("willsetmissed", S, r"/\s*(?:willSet|didSet)\b/", r"/\s*(?:didSet)\b/"),
    Mutant("anyflagname", S, r"name.wholeMatch(of: /is(?:Loading|Fetching|Refreshing)\w*/) != nil", "true"),
    Mutant("fetchingmissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Refreshing)\w*/"),
    Mutant("refreshingmissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Fetching)\w*/"),
    Mutant("longernamemissed", S, r"/is(?:Loading|Fetching|Refreshing)\w*/", r"/is(?:Loading|Fetching|Refreshing)/"),
    Mutant("anyflagtype", S, '[nil, "Bool"].contains(typeName)', "true"),
    Mutant("annotatedmissed", S, '[nil, "Bool"].contains(typeName)', "typeName == nil"),
    Mutant("inferredmissed", S, '[nil, "Bool"].contains(typeName)', 'typeName == "Bool"'),
    Mutant("requirederrortoo", S, "$0.isOptional", "true"),
    Mutant("anyoptional", S, '$0.name.hasSuffix("Error")', "true"),
]
