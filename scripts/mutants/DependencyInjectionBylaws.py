# Planted bugs for DependencyInjectionBylaws; run with `just mutate DependencyInjectionBylaws`. See scripts/mutate.py.
#
# Each mutant is Mutant(name, file, old, new), where `old` occurs once in Sources/DependencyInjectionBylaws/<file>
# (or `nth=` picks one), and mode="stmt" replaces whole statements rather than an expression.
# Every mutant must be caught; one that survives needs a test, or a note here saying why it is
# equivalent to the original.
#
# Known equivalent mutants (they survive by design): none.
#
# DependencyInjectionBylaws.pins.json beside this file names the tests that caught each mutant; `just mutate` writes
# it, and it is committed. LIMIT, when set, is how many seconds a bundle may run under a mutant
# before it counts as caught (120 by default).

TESTS = ["DependencyInjectionBylawsTests"]

F = "FactoriesReturnProtocols.swift"
H = "NoHandResolvedDependencies.swift"

# A mutant leaves its `old` in the else branch, where a later mutant of the same text finds it, so
# mutants of a whole expression come before those of its parts.
MUTANTS = [
    Mutant("membersofittoo", H, 'false', 'true', nth=1),
    Mutant("defaultmissed", H, 'true', 'false', nth=0),
    Mutant("otherid", H, r'"no-hand-resolved-dependencies"', r'"macros"'),
    Mutant("othername", H, r'"A type holds a dependency with an injection macro, never one it resolved by hand"', r'"Use the macros"'),
    Mutant("shorthint", H, r'"hold it with a macro, such as `@ConstructorInjected(Container.clock) var clock: AnyClock<Duration>`"', r'"use a macro"'),
    Mutant("discardedtoo", H, r'$0.target.text != "_"', r'true'),
    Mutant("anycallee", H, r'expression?.calledExpression?.text.wholeMatch(of: /Container\.\w+/) != nil', r'true'),
    Mutant("effectsignored", H, r'ancestors.prefix { [.tryExpression, .awaitExpression].contains($0.kind) }.last ?? self', r'self'),
    Mutant("trymissed", H, r'[.tryExpression, .awaitExpression]', r'[.awaitExpression]'),
    Mutant("awaitmissed", H, r'[.tryExpression, .awaitExpression]', r'[.tryExpression]'),
    Mutant("getterstoo", H, r'initialValues.contains(start) && user.isAMemberOfAType', r'user.isAMemberOfAType'),
    Mutant("localstoo", H, r'initialValues.contains(start) && user.isAMemberOfAType', r'initialValues.contains(start)'),
    Mutant("anyuseininit", H, r'assignedValues.contains(start) && call.isInAnInitializer', r'call.isInAnInitializer'),
    Mutant("anyassignment", H, r'assignedValues.contains(start) && call.isInAnInitializer', r'assignedValues.contains(start)'),
    Mutant("conditionalmissed", H, r'$0.kind != .conditionalCompilation', r'true'),
    Mutant("closuresininit", H, r'[.closureExpression, .functionDeclaration, .initializerDeclaration, .variableDeclaration]', r'[.functionDeclaration, .initializerDeclaration, .variableDeclaration]'),
    Mutant("actormissed", H, r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]', r'[.classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]'),
    Mutant("classmissed", H, r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]', r'[.actorDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]'),
    Mutant("enummissed", H, r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]', r'[.actorDeclaration, .classDeclaration, .extensionDeclaration, .structDeclaration]'),
    Mutant("extensionmissed", H, r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]', r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .structDeclaration]'),
    Mutant("structmissed", H, r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration, .structDeclaration]', r'[.actorDeclaration, .classDeclaration, .enumDeclaration, .extensionDeclaration]'),
    Mutant("otherfactoryid", F, r'"factories-return-protocols"', r'"factories"'),
    Mutant("otherfactoryname", F, r'"A factory returns the protocol, not the type that implements it"', r'"Return protocols"'),
    Mutant("shortfactoryhint", F, r'"return it as the protocol, such as `Factory { _Search() as any Search }`"', r'"cast it"'),
    Mutant("anytypeconforms", F, r'!protocols.isDisjoint(with: $0.allInheritedTypes)', r'true'),
    Mutant("anyextension", F, r'property.isInAnExtensionOfContainer', r'true'),
    Mutant("declaredtoo", F, r'!property.declaresItsType', r'true'),
    Mutant("underscoremissed", F, r'type.hasPrefix("_") || conformers.contains(type)', r'conformers.contains(type)'),
    Mutant("conformermissed", F, r'type.hasPrefix("_") || conformers.contains(type)', r'type.hasPrefix("_")'),
    Mutant("modulenamemissed", F, r'/\bextension (?:\w+\.)?Container\b/', r'/\bextension Container\b/'),
    Mutant("containerprefix", F, r'/\bextension (?:\w+\.)?Container\b/', r'/\bextension (?:\w+\.)?Container/'),
    Mutant("anywherecolon", F, r'/[^={]*\b(?:let|var) \w+\s*:/', r'/(?s).*\b(?:let|var) \w+\s*:/'),
    Mutant("anycallasfactory", F, r'factory.expression?.calledExpression?.text == "Factory"', r'true'),
    Mutant("casttoo", F, r'closure.text[end...].prefixMatch(of: /\s*as\b/) == nil', r'true'),
    Mutant("returnmissed", F, r'[.returnStatement, .tryExpression, .awaitExpression]', r'[.tryExpression, .awaitExpression]'),
    Mutant("trymissedinfactory", F, r'[.returnStatement, .tryExpression, .awaitExpression]', r'[.returnStatement, .awaitExpression]'),
    Mutant("awaitmissedinfactory", F, r'[.returnStatement, .tryExpression, .awaitExpression]', r'[.returnStatement, .tryExpression]'),
    Mutant("initmissed", F, r'made.expression?.calledExpression?.text.replacing(/\.init$/, with: "")', r'made.expression?.calledExpression?.text'),
    Mutant("declaredresulttoo", F, r'!closure.declaresItsResult', r'true'),
    Mutant("anyarrow", F, r'/\{[^{}]*->[^{}]*\sin\s/', r'/(?s)\{.*->.*\sin\s/'),
]
