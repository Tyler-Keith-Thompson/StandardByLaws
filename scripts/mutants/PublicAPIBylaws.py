# Planted bugs for PublicAPIBylaws; run with `just mutate PublicAPIBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/PublicAPIBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# PublicAPIBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["PublicAPIBylawsTests"]

F = "LabelledFlags.swift"
T = "TypedErrors.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    Mutant("otherid", F, '"labelled-flags"', '"flags"'),
    Mutant("othername", F, '"A call says what its Boolean flag means"', '"Flags have labels"'),
    Mutant("shorthint", F, '"label the flag, or take an enum whose cases name each behavior"', '"label it"'),
    Mutant("internalfunctionstoo", F, "$0.visibility >= .public && !$0.isOverride", "$0.isOverride == false"),
    Mutant("overridestoo", F, "!$0.isOverride", "true"),
    Mutant("internalinitializerstoo", F, "$0.visibility >= .public && $0.parameters.hideAFlag", "$0.parameters.hideAFlag"),
    Mutant("requirementsmissed", F, "required.filter { flagged($0) }", "[]"),
    Mutant("leadingflagtoo", F, 'first?.typeName != "Bool"', "true"),
    Mutant("labelledtoo", F, "$0.label == nil", "true"),
    Mutant("anytype", F, '$0.typeName == "Bool"', "true"),
    # Typed errors.
    Mutant("othererrorid", T, '"typed-errors"', '"errors"'),
    Mutant("othererrorname", T, '"A public function names the type of error it throws"', '"Errors have types"'),
    Mutant("shorterrorhint", T, '"declare the error\'s type, as in `throws(LoadError)`"', '"type it"'),
    Mutant("requirederrorsmissed", T, "required.filter { untyped($0) }", "[]"),
    Mutant("internalthrowstoo", T, "function.visibility >= .public", "true"),
    Mutant("overriddenthrowstoo", T, "!function.isOverride", "true"),
    Mutant("boundfunctionstoo", T, '!bound.contains(function.enclosingTypeName?.unqualified ?? "")', "true"),
    Mutant("boundinitializerstoo", T, '!bound.contains(initializer.enclosingTypeName?.unqualified ?? "")', "true"),
    Mutant("extensionsmissed", T, "(declared + refined + extended)", "(declared + refined)"),
    Mutant("declarationsmissed", T, "(declared + refined + extended)", "(refined + extended)"),
    Mutant("refinedmissed", T, "(declared + refined + extended)", "(declared + extended)"),
    Mutant("anyinheritance", T, "!familiar.contains($0.unqualified)", "true"),
    Mutant("protocolsunfamiliar", T, "known + types.map(\\.name) + protocols.map(\\.name)", "types.map(\\.name) + known"),
    Mutant("typesunfamiliar", T, "known + types.map(\\.name)", "known"),
    Mutant("qualifiedextensions", T, "$0.extendedTypeName.unqualified", "$0.extendedTypeName"),
    Mutant("closurefunctionstoo", T, "!function.parameters.leaveTheErrorOpen", "true"),
    Mutant("anyfunction", T, "function.hasABareThrows", "true"),
    Mutant("internalinitsthrowtoo", T, "initializer.visibility >= .public", "true"),
    Mutant("closureinitializerstoo", T, "!initializer.parameters.leaveTheErrorOpen", "true"),
    Mutant("anyinitializer", T, "initializer.hasABareThrows", "true"),
    Mutant("closuresonly", T, r'/\bthrows\b|(?:^|[ .])(?:Encoder|Decoder)$/', r'/\bthrows\b/'),
    Mutant("codersonly", T, r'/\bthrows\b|(?:^|[ .])(?:Encoder|Decoder)$/', r'/(?:^|[ .])(?:Encoder|Decoder)$/'),
    Mutant("anycoder", T, r'/\bthrows\b|(?:^|[ .])(?:Encoder|Decoder)$/', r'/\bthrows\b|(?:^|[ .])(?:Encoder|Decoder)/'),
    Mutant("typedtoo", T, 'token.next?.text != "("', "true"),
    Mutant("rethrowstoo", T, 'token.text == "throws"', "true"),
    Mutant("nestedthrowstoo", T, "depth == 0", "true"),
]
