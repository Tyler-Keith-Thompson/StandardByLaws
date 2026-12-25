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
]
