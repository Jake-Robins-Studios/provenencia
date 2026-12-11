import Foundation

/// A cached value that drops the rows a write deleted: what `CatalogQueryPatch.deletedRows`
/// removes with no read (a `Sendable` one, as its patch captures the type). A list (`[Row]`, `CatalogListRows`) holds one kind of row, so its
/// descriptor binds the entity and the list ignores it; a page (`CatalogSourceWorkspace`, the
/// Evidence graph's `EvidenceGraphRows`) holds several, so each switches on it.
protocol CatalogRemovableRows {
    /// Drops the rows of `entity` whose ids are in `ids`. Returns whether any row went; an id the
    /// value lacks, or an entity it holds no rows of, changes nothing.
    mutating func removeRows(of entity: CatalogDeletedEntity, ids: Set<String>) -> Bool
}

extension Array: CatalogRemovableRows where Element: Identifiable & Equatable, Element.ID == String {
    mutating func removeRows(of _: CatalogDeletedEntity, ids: Set<String>) -> Bool {
        removeAll(ids: ids)
    }
}
