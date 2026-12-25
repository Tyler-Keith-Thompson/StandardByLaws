public import Bylaws

// A group is a plain array, so `+` combines two and a project's own bylaws go in by the same rule.
extension [Bylaw] {
    /// The rules that check `codebase`, one for each bylaw, in order.
    ///
    /// A bylaw that is in the group twice, as when two groups share it, has one rule: the first one's.
    public func rules(for codebase: Codebase) -> [Rule] {
        var ids: Set<Rule.ID> = []
        return filter { ids.insert($0.id).inserted }.map { $0.rule(for: codebase) }
    }

    /// The group without `bylaw`.
    ///
    /// - Throws: `BylawNotInGroup` if the group doesn't hold it.
    public func without(_ bylaw: Bylaw) throws(BylawNotInGroup) -> [Bylaw] {
        try requireBylaw(bylaw)
        return filter { $0.id != bylaw.id }
    }

    /// The group with `bylaw` reporting its violations as warnings, which don't fail the run.
    ///
    /// - Throws: `BylawNotInGroup` if the group doesn't hold it.
    public func advisory(_ bylaw: Bylaw) throws(BylawNotInGroup) -> [Bylaw] {
        try requireBylaw(bylaw)
        return map { $0.id == bylaw.id ? $0.enforced(as: .advisory) : $0 }
    }

    private func requireBylaw(_ bylaw: Bylaw) throws(BylawNotInGroup) {
        guard contains(where: { $0.id == bylaw.id }) else { throw BylawNotInGroup() }
    }
}

extension Bylaw {
    fileprivate func enforced(as enforcement: Enforcement) -> Bylaw {
        var bylaw = self
        bylaw.enforcement = enforcement
        return bylaw
    }
}
