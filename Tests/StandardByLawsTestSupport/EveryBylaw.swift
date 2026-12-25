public import BylawDefinitions
import DependencyInjectionBylaws
import ModuleBylaws
import PublicAPIBylaws
import SeamBylaws
import StateBylaws
import TestBylaws

extension [Bylaw] {
    /// Every bylaw this package defines, the opt-in groups' too. `just bylaw-docs` writes a page for each,
    /// and `EveryBylawTests` checks each one and fails when a definition is missing here.
    ///
    /// Add groups up here, never a bylaw by itself: adopters run the groups, so they'd never run it.
    public static var all: [Bylaw] { seams + state + publicAPI + modules + tests + dependencyInjection }
}
