# Planted bugs for SeamBylaws; run with `just mutate SeamBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/SeamBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# SeamBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["SeamBylawsTests"]

B = "NoSharedSingletons.swift"
S = "SharedInstances.swift"
C = "InjectedClocks.swift"
H = "HiddenImplementations.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    # The definition and its matcher.
    Mutant("otherid", B, '"no-shared-singletons"', '"no-singletons"'),
    Mutant("othername", B, '"Dependencies are injected, not reached through a shared instance"', '"Dependencies are injected"'),
    Mutant("shorthint", B, '"take the value as a dependency, behind a protocol, instead of sharing an instance"', '"inject it"'),
    Mutant("instancestoo", B, "property.isStatic", "true"),
    Mutant("privatetoo", B, "property.visibility > .fileprivate", "true"),
    Mutant("fileprivatetoo", B, "property.visibility > .fileprivate", "property.visibility > .private"),
    Mutant("publiconly", B, "property.visibility > .fileprivate", "property.visibility >= .public"),
    Mutant("tasklocaltoo", B, '!property.hasAttribute("TaskLocal")', "true"),
    # Which types count.
    Mutant("anynamesake", S, "nearby.isEmpty ? reachable : nearby", "reachable"),
    Mutant("privatenamesake", S, "named.filter { $0.visibility > .fileprivate }", "named"),
    Mutant("undeclaredtoo", S, "!candidates.isEmpty", "true"),
    Mutant("valuetypestoo", S, "(type.isClass || type.isActor)", "true"),
    Mutant("classesmissed", S, "type.isClass", "false"),
    Mutant("actorsmissed", S, "type.isActor", "false"),
    Mutant("privatetypestoo", S, "type.visibility > .fileprivate", "true"),
    Mutant("globalactorstoo", S, '!type.hasAttribute("globalActor")', "true"),
    Mutant("mainactorexempt", S, '"globalActor"', '"MainActor"'),
    # Which properties are stored.
    Mutant("computedtoo", S, "accessors.prefixMatch(of: .observer) != nil", "true"),
    Mutant("observedmissed", S, "accessors.prefixMatch(of: .observer) != nil", "false"),
    Mutant("didsetmissed", S, r"/\s*(?:willSet|didSet)\b/", r"/\s*(?:willSet)\b/"),
    Mutant("willsetmissed", S, r"/\s*(?:willSet|didSet)\b/", r"/\s*(?:didSet)\b/"),
    Mutant("unwrappedcallmissed", S, '["!"]', "[]"),
    # Which types they hold.
    Mutant("annotationignored", S, "annotation.names(declaringType)", "false"),
    Mutant("callignored", S, "call.calledExpression.names(declaringType)", "false"),
    Mutant("anycall", S, "call.calledExpression.names(declaringType)", "true"),
    Mutant("innercall", S, "(try? call.source.text).map { $0 == value } == true", "true"),
    Mutant("trymissed", S, r"/(?:(?:try[!?]?|await|unsafe)\s+)*/", r"/(?:(?:await|unsafe)\s+)*/"),
    Mutant("awaitmissed", S, r"/(?:(?:try[!?]?|await|unsafe)\s+)*/", r"/(?:(?:try[!?]?|unsafe)\s+)*/"),
    Mutant("unsafemissed", S, r"/(?:(?:try[!?]?|await|unsafe)\s+)*/", r"/(?:(?:try[!?]?|await)\s+)*/"),
    # How a type's name is read.
    Mutant("genericsmissed", S, "/<.*>/", "/<>/"),
    Mutant("optionalmissed", S, '["?", "!"]', '["!"]'),
    Mutant("unwrappedmissed", S, '["?", "!"]', '["?"]'),
    Mutant("initmissed", S, 'written.last == "init"', "false"),
    Mutant("implicitinittoo", S, "!written.isEmpty", "true"),
    Mutant("selfmissed", S, 'written == ["Self"]', "false"),
    Mutant("qualifiedmissed", S, "declared.suffix(written.count)", "declared.suffix(1)"),
    # Injected clocks.
    Mutant("otherclockid", C, '"injected-clocks"', '"clocks"'),
    Mutant("shortclockhint", C, '"take a clock as a dependency, such as `any Clock<Duration>`, and wait or tell the time with it"', '"inject it"'),
    Mutant("generictaskmissed", C, r"/Task(?:<.*>)?\.sleep/", r"/Task\.sleep/"),
    Mutant("clockargumentignored", C, '$0.label == "clock"', "false"),
    Mutant("newclockargument", C, 'clock.isNewClock || [".continuous", ".suspending"].contains(clock)', 'clock.hasPrefix(".")'),
    Mutant("continuousargument", C, '".continuous"', '"continuous"'),
    Mutant("suspendingargument", C, '".suspending"', '"suspending"'),
    Mutant("variablestoo", C, "!$0.isMutable", "true"),
    Mutant("anyconstant", C, "$0.initialValue?.text.isNewClock == true", "true"),
    Mutant("instantstoo", C, r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.now)/", r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.\w+)/"),
    Mutant("measuretoo", C, r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.now)/", r"/(?:Continuous|Suspending)Clock(?:\(\)\.\w+|\.now)/"),
    Mutant("nowmissed", C, r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.now)/", r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+)/"),
    Mutant("newclockusemissed", C, r"/(?:Continuous|Suspending)Clock(?:\(\)\.(?!measure\b)\w+|\.now)/", r"/(?:Continuous|Suspending)Clock(?:\.now)/"),
    Mutant("clockinitmissed", C, r"/(?:Continuous|Suspending)Clock(?:\.init)?\(\)/", r"/(?:Continuous|Suspending)Clock\(\)/"),
    # Hidden implementations.
    Mutant("otherhiddenid", H, '"hidden-implementations"', '"hidden"'),
    Mutant("shorthiddenhint", H, '"make the type internal, and give callers the protocol"', '"hide it"'),
    Mutant("packagetoo", H, "type.visibility >= .public", "type.visibility >= .package"),
    Mutant("openmissed", H, "type.visibility >= .public", "type.visibility == .public"),
    Mutant("anyprotocol", H, "protocols.contains($0)", "true"),
    Mutant("conformanceignored", H, "type.conforms(to: $0)", "true"),
    Mutant("underscoremissed", H, 'hasPrefix("_")', "false"),
    Mutant("livemissed", H, 'hasPrefix("Live")', "false"),
    Mutant("implmissed", H, 'hasSuffix("Impl")', "false"),
]
