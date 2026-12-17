import Foundation

/// Which ids of a write a patch or refresh follows: row or key ids, or one
/// token for a catalog-wide slot. Each slot carries its own.
enum CatalogQueryFollows: Sendable, Hashable {
    /// `CatalogWriteEffects.handleScopes`: Person, Event, Place and Organization
    /// handles, and associations.
    case handle
    /// `CatalogWriteEffects.sourceScopes`.
    case source
    /// The key ids of one entry of `CatalogWriteEffects.reads`.
    case reads(CatalogRead)
    /// `CatalogWriteEffects.touchedHandles`: every handle a write changed or
    /// whose summary it changed.
    case touchedHandles
    /// `CatalogWriteEffects.evidenceGraphs`.
    case evidenceGraphs
    /// `CatalogWriteEffects.patchedEvidenceGraphs`: the graphs a write's reply patches.
    case patchedEvidenceGraphs
    /// `CatalogWriteEffects.reloadedEvidenceGraphs`: the graphs to read whole.
    case reloadedEvidenceGraphs
    /// The union of the members' ids, in first-seen order. Members are row slots.
    indirect case anyOf([CatalogQueryFollows])
    /// The first slot's ids less the second's, in the first's order. Members are row slots.
    indirect case excluding(CatalogQueryFollows, CatalogQueryFollows)
    /// One catalog-wide list of `CatalogWriteEffects.lists`. A catalog-wide slot
    /// names no row, so it reports one token when the write moved it and is
    /// used only with `applyHiddenPolicyOnAny(follows:where:)`.
    case list(CatalogList)
    /// `CatalogWriteEffects.structure`. Catalog-wide, as `list(_:)`.
    case structure
    /// `CatalogWriteEffects.deleted`: the ids of one entity a write deleted.
    case deleted(CatalogDeletedEntity)

    /// Whether the slot names no row: it reports one token when the write moved
    /// it. The constructors that read a slot as row or key ids refuse one.
    var isCatalogWide: Bool {
        switch self {
        case .list, .structure:
            return true
        case .handle, .source, .reads, .touchedHandles, .evidenceGraphs, .patchedEvidenceGraphs,
             .reloadedEvidenceGraphs, .anyOf, .excluding, .deleted:
            return false
        }
    }

    /// The ids of a write that this slot follows.
    func ids(in effects: CatalogWriteEffects) -> [String] {
        switch self {
        case .handle:
            return effects.handleScopes
        case .source:
            return effects.sourceScopes
        case .reads(let read):
            return effects.reads.first { $0.read == read }?.ids ?? []
        case .touchedHandles:
            return effects.touchedHandles
        case .evidenceGraphs:
            return effects.evidenceGraphs
        case .patchedEvidenceGraphs:
            return effects.patchedEvidenceGraphs
        case .reloadedEvidenceGraphs:
            return effects.reloadedEvidenceGraphs
        case .anyOf(let members):
            var seen = Set<String>()
            return members.flatMap { $0.ids(in: effects) }.filter { seen.insert($0).inserted }
        case .excluding(let kept, let dropped):
            let drop = Set(dropped.ids(in: effects))
            return kept.ids(in: effects).filter { !drop.contains($0) }
        case .list(let list):
            return effects.lists.contains(list) ? [list.rawValue] : []
        case .structure:
            return effects.structure ? ["structure"] : []
        case .deleted(let entity):
            return effects.deletedIDs(of: entity)
        }
    }

    /// Row-id slots name ids; a catalog-wide slot names none.
    func requireRowIDs() {
        if case .anyOf(let members) = self {
            precondition(!members.isEmpty, "anyOf names no slot")
            members.forEach { $0.requireRowIDs() }
            return
        }
        if case .excluding(let kept, let dropped) = self {
            kept.requireRowIDs()
            dropped.requireRowIDs()
            return
        }
        precondition(!isCatalogWide, "a catalog-wide slot names no ids; use applyHiddenPolicyOnAny(follows:where:)")
    }
}
