// Written by hand: `just modules` generates StandardByLaws.swift alone.

public import BylawDefinitions
import ModuleBylaws
import PublicAPIBylaws
import SeamBylaws
import StateBylaws
import TestBylaws

extension [Bylaw] {
    /// Every bylaw that holds in any Swift project: the groups of each module `import StandardByLaws`
    /// brings in. The opt-in modules' groups aren't in it.
    public static var generic: [Bylaw] { seams + state + publicAPI + modules + tests }
}
