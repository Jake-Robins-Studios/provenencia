import Foundation

/// One in-place update of a warmed cache key. `follows == nil` means the patch
/// reads the mutation (an enriched Source); otherwise the session passes the
/// ids that `follows` names. Array order on a descriptor is composition order.
struct CatalogQueryPatch: Sendable {
    var follows: CatalogQueryFollows?
    let apply: @MainActor @Sendable (
        WorkspaceSession, CatalogQueryKey, Set<String>, CatalogActivity, CatalogMutation?
    ) -> CatalogPatchResult

    /// Moves each row whose id is in the set and whose revision is older than
    /// the write's. A row only moves forward; nothing is fetched. A write with
    /// no activity moves nothing.
    static func lastUpdated<Rows: CatalogLastUpdatedRows>(
        _: Rows.Type,
        follows: CatalogQueryFollows
    ) -> Self {
        follows.requireRowIDs()
        return Self(follows: follows) { session, key, ids, activity, _ in
            guard activity.revision > 0 else { return .unchanged }
            return session.patchCached(key, as: Rows.self) { rows in
                rows.moveActivity(ids: ids, activity: activity)
            }
        }
    }

    /// Drops the rows of the ids a write reports deleted for one entity from a cached value: a
    /// list, or a page that holds rows of that entity (`CatalogRemovableRows`). Nothing is
    /// fetched; a row the value lacks changes nothing, and any stale flag stays.
    static func deletedRows<Rows: CatalogRemovableRows & Sendable>(
        _: Rows.Type,
        of entity: CatalogDeletedEntity
    ) -> Self {
        let follows = CatalogQueryFollows.deleted(entity)
        follows.requireRowIDs()
        return Self(follows: follows) { session, key, ids, _, _ in
            session.patchCached(key, as: Rows.self) { rows in
                rows.removeRows(of: entity, ids: ids)
            }
        }
    }

    /// Puts the mutation's Source into the Sources list: it replaces the row
    /// with the same id. An update or type change of a row the list lacks adds
    /// nothing: a new row arrives by the `source_holdings` re-read. Leaves any
    /// stale flag: other rows may still owe a reload.
    static func sourceRow() -> Self {
        row(CatalogSource.self, patched: { $0.patchedSource })
    }

    /// Writes the mutation's Source type onto the cached types list: replaces the row with the
    /// same id (`.createdSourceType`, `.updatedSourceType`), and a `.createdSourceType` appends its
    /// row when the list lacks it (the list sorts for display). Leaves any stale flag.
    static func sourceTypeRow() -> Self {
        row(CatalogSourceType.self, patched: { $0.patchedSourceType })
    }

    /// Writes the mutation's metadata field onto the cached fields list: replaces the row with
    /// the same id (`.createdMetadataField`, `.updatedMetadataField`), and a `.createdMetadataField`
    /// appends its row when the list lacks it. Leaves any stale flag.
    static func metadataFieldRow() -> Self {
        row(CatalogMetadataField.self, patched: { $0.patchedMetadataField })
    }

    /// The row patch of a cached list: replaces the row with the same id, and appends the
    /// mutation's row when the list lacks it only if the mutation creates it
    /// (`CatalogMutation.createsRow`); otherwise a row the list lacks adds nothing.
    static func row<Row: Identifiable & Equatable & Sendable>(
        _: Row.Type,
        patched: @escaping @Sendable (CatalogMutation) -> Row?
    ) -> Self where Row.ID == String {
        Self(follows: nil) { session, key, _, _, mutation in
            guard let mutation else { return .unchanged }
            guard let row = patched(mutation) else { return .unchanged }
            let appends = mutation.createsRow
            return session.patchCached(key, as: [Row].self) { rows in
                rows.upsert(row, appends: appends)
            }
        }
    }

    /// The patch of one cached value per own id (a page or a type's suggestion list): `change`
    /// reads the mutation and answers the id it names and the edit to make, or nil when the
    /// mutation is not its own. The edit runs only on the key of that kind and id, and answers
    /// whether it changed the value. A key of another kind or id, or one with no value, is left
    /// alone; a stale flag stays.
    ///
    /// `coveredBy` names the ids the patch gets (the patch's `follows`; a patch may read the
    /// mutation either way). A key of that kind whose id the write reported there, and whose
    /// mutation does not name that id (no mutation, or one for another id), answers `.needsReload`:
    /// the write changed the key in a way the mutation does not cover.
    static func ownKey<Value>(
        _ kind: CatalogQueryKey.Kind,
        as _: Value.Type,
        coveredBy: CatalogQueryFollows? = nil,
        _ change: @escaping @Sendable (CatalogMutation) -> (ownId: String, edit: @Sendable (inout Value) -> Bool)?
    ) -> Self {
        coveredBy?.requireRowIDs()
        return Self(follows: coveredBy) { session, key, ids, _, mutation in
            let own = mutation.flatMap(change)
            if coveredBy != nil, key.kind == kind, let ownId = key.ownId, ids.contains(ownId), own?.ownId != ownId {
                return .needsReload
            }
            guard let (ownId, edit) = own else { return .unchanged }
            guard key.kind == kind, key.ownId == ownId else { return .unchanged }
            return session.patchCached(key, as: Value.self, edit)
        }
    }

    /// Writes the mutation's Source onto the cached page shell. A partial
    /// patch: a page marked stale stays stale and reloads on its next visit.
    static func updatedSourceShell() -> Self {
        ownKey(.fixed(.sourceWorkspace), as: CatalogSourceWorkspace.self) { mutation in
            guard let source = mutation.patchedSource else { return nil }
            return (source.id, { workspace in
                workspace.source = source
                return true
            })
        }
    }

    /// Writes a Source page write's rows onto the cached page, in order, with no reload: one
    /// patch for every row the page saves (`CatalogSourcePageWrite`). A write the page already
    /// holds, or names a row it lacks, changes nothing and bumps no revision. A partial patch like
    /// `updatedSourceShell()`: a page marked stale stays stale.
    static func sourcePageWrite() -> Self {
        ownKey(.fixed(.sourceWorkspace), as: CatalogSourceWorkspace.self) { mutation in
            guard case .wroteSourcePage(let sourceId, let writes) = mutation else { return nil }
            return (sourceId, { workspace in
                var changed = false
                for write in writes where workspace.write(write) { changed = true }
                return changed
            })
        }
    }

    /// Writes an Observation write's rows onto the cached Evidence graph, in order, with no
    /// reload: one patch for every row the composer saves (`CatalogEvidenceGraphWrite`). It runs
    /// for the graphs the write reports patched (`patchedEvidenceGraphs`); a patched graph the
    /// mutation does not carry reloads (`.needsReload`). A write the graph already holds, or names
    /// a row it lacks, changes nothing. A partial patch like `sourcePageWrite()`: a graph marked
    /// stale stays stale.
    static func evidenceGraphWrite() -> Self {
        ownKey(.fixed(.evidenceGraph), as: EvidenceGraphRows.self, coveredBy: .patchedEvidenceGraphs) { mutation in
            guard case .wroteEvidenceGraph(let graphId, let writes) = mutation else { return nil }
            return (graphId, { rows in
                var changed = false
                for write in writes where rows.write(write) { changed = true }
                return changed
            })
        }
    }

    /// Writes a Citation board write's rows into the `metadata` of the listed Citation of that id, in
    /// every cached list that holds it, so the count and the board follow the write with no reload.
    /// A Citation no list holds, or one whose board already reads so, changes nothing. A partial
    /// patch like `typeSuggestionCount()`: a list marked stale stays stale.
    static func citationBoardWrite() -> Self {
        Self(follows: nil) { session, key, _, _, mutation in
            guard case .wroteCitationBoard(let citationId, let entries)? = mutation else { return .unchanged }
            return session.patchCached(key, as: [CatalogListedCitation].self) { rows in
                guard let index = rows.indices.first(where: { rows[$0].id == citationId }),
                      rows[index].metadata != entries
                else { return false }
                rows[index].metadata = entries
                return true
            }
        }
    }

    /// Writes a suggestion write's reply onto the cached suggestions of the type it names.
    /// A key of another type, or one with no value, is left alone.
    static func typeSuggestions() -> Self {
        ownKey(.fixed(.typeSuggestions), as: [CatalogTypeSuggestion].self) { mutation in
            guard case .wroteTypeSuggestions(let typeId, let edit) = mutation else { return nil }
            return (typeId, { suggestions in
                guard suggestions != edit.suggestions else { return false }
                suggestions = edit.suggestions
                return true
            })
        }
    }

    /// Writes a suggestion write's count onto the type's row of the cached types list, so the
    /// list's Fields column follows with no reload. A type the list lacks adds nothing.
    static func typeSuggestionCount() -> Self {
        Self(follows: nil) { session, key, _, _, mutation in
            guard case .wroteTypeSuggestions(let typeId, let edit)? = mutation else { return .unchanged }
            return session.patchCached(key, as: [CatalogSourceType].self) { rows in
                guard let index = rows.indices.first(where: { rows[$0].id == typeId }),
                      rows[index].suggestedFieldCount != edit.suggestedFieldCount
                else { return false }
                rows[index].suggestedFieldCount = edit.suggestedFieldCount
                return true
            }
        }
    }
}
