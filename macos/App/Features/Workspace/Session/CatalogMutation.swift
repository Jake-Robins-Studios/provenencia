import Foundation

/// Workspace catalog write that may patch or bust cached queries.
enum CatalogMutation: Sendable, Equatable {
    /// Patch path: update list row + cached workspace shell synchronously.
    case updatedSource(CatalogSource)

    /// Patch the same shell as `updatedSource`, then bust: the engine derives a
    /// source's suggested metadata rows from its type, and counts sources per
    /// type, so neither survives the move.
    case changedSourceType(CatalogSource)

    /// Add type: the row the engine returned, which the Source types list takes as a new row
    /// (`CatalogQueryPatch.sourceTypeRow()`). Patch-only.
    case createdSourceType(CatalogSourceType)

    /// Save on a Source type's page: the row the engine returned, which the cached types list
    /// takes in place of its row (`CatalogQueryPatch.sourceTypeRow()`). Patch-only.
    case updatedSourceType(CatalogSourceType)

    /// Add field: the row the engine returned, which the Metadata fields list takes as a new row
    /// (`CatalogQueryPatch.metadataFieldRow()`). Patch-only.
    case createdMetadataField(CatalogMetadataField)

    /// A field was relabelled: the row the engine returned, which the cached fields list takes in
    /// place of its row. Each Source page restates the field's derived rows, which
    /// `source_vocabulary` cannot tell from a field create, so this also names the Source pages.
    case updatedMetadataField(CatalogMetadataField)

    /// Add or remove a suggested field on a type's page. The join is not audited and
    /// reports no effects, so the mutation carries the reply: the type's
    /// one suggestion list and its count, which `CatalogQueryPatch.typeSuggestions()` and
    /// `.typeSuggestionCount()` write into the cache with no reload. Every cached Source
    /// page derives its suggested rows from the type, so each is marked stale.
    case wroteTypeSuggestions(typeId: String, edit: CatalogTypeSuggestionEdit)

    /// Bust-only: a Save carried citation formats. Every Source page derives which
    /// fields its type's formats need from them, so each cached page is marked stale.
    case changedCitationFormats(typeId: String)

    /// Patch-only: the rows a Source page write returned (notes, credibility, Artifacts, metadata
    /// boards of any owner), which `CatalogQueryPatch.sourcePageWrite()` writes into the cached
    /// page in order with no reload. The write's effects still reload what they name.
    case wroteSourcePage(sourceId: String, writes: [CatalogSourcePageWrite])

    /// Patch-only: the rows an Observation write returned (the composer's add, update and delete),
    /// which `CatalogQueryPatch.evidenceGraphWrite()` writes into the cached graph with no reload.
    /// The write's effects name the graph in `patchedEvidenceGraphs`; the rest of what they name
    /// still reloads.
    case wroteEvidenceGraph(graphId: String, writes: [CatalogEvidenceGraphWrite])
}

/// A catalog-wide list a write changed. The raw values are Go's
/// `effects.List` wire keys (`WriteEffects.lists`); a key this build does not
/// know is dropped when the effects are decoded.
enum CatalogList: String, Sendable, CaseIterable {
    /// A Source type's label, description or icon, or a metadata field, changed. A format-only
    /// type write reports `metadataFieldUsage` instead.
    case sourceVocabulary = "source_vocabulary"
    /// A subject type, Property or Property term label, or a subject type's
    /// Property binding, changed.
    case propertyVocabulary = "property_vocabulary"
    /// An Observation was created, deleted or moved to another Property, or a
    /// Property term was written, so the Properties page's used-by counts may
    /// have changed (`.usedBy(project:kind:)`).
    case propertyUsage = "property_usage"
    /// A metadata value was created or deleted on a Source, Artifact,
    /// Evidence graph or Citation, or a Source type's citation format was written or its type
    /// deleted, so the field list's `usedBy` counts changed.
    case metadataFieldUsage = "metadata_field_usage"
    /// A Source was created, deleted or moved to another type, so a Source
    /// type's `usedBy` count changed.
    case sourceTypeUsage = "source_type_usage"
    /// A Source or a handle (of any type) was created, deleted or merged, so a
    /// sidebar count may have changed. It names no cache key: the session
    /// recounts (`WorkspaceSession.onNavCountsMoved`).
    case counts = "counts"
    /// A name format or alias table changed. No key follows it yet: a name rules
    /// editor's plan decides what the app reloads.
    case nameRules = "name_rules"
}

/// A vocabulary kind whose rows' used-by counts are read apart from the rows
/// (`GenealogyStore.getUsedBy`). The raw values are Go's `deleteimpact` kinds,
/// pinned to the vocabulary bucket by `swift_vocabulary_test.go`; a vocabulary
/// moves its count out of its row by adding a case.
enum CatalogUsedByKind: String, Sendable, CaseIterable {
    case property = "property"

    /// The catalog-wide list whose write moves this kind's counts.
    var usageList: CatalogList {
        switch self {
        case .property: .propertyUsage
        }
    }
}

/// A keyed partial read a write moved, per id of the read's key table
/// (Evidence graphs for `citations`, `citation_boards` and `evidence_graph_progress`, Sources for
/// `evidence_graphs`, `source_boards`, `source_holdings` and `source_records`, metadata fields for
/// `field_boards`), which a cache follows by its own key or by the ids its value holds. The raw values are
/// Go's `effects.Read` wire keys (`WriteEffects.reads`); a key this build does
/// not know is dropped when the effects are decoded.
enum CatalogRead: String, Sendable, CaseIterable {
    /// The citation counts and the citations by Artifact of a graph.
    case citations = "citations"
    /// The Citation boards of a graph's Citations: their own and inherited metadata values.
    case citationBoards = "citation_boards"
    /// The Subject, filed and Observation counts of a graph.
    case evidenceGraphProgress = "evidence_graph_progress"
    /// The graphs of a Source with their linked Artifacts (the graph list).
    case evidenceGraphs = "evidence_graphs"
    /// Every board entry that embeds a metadata field, keyed by the field: a rewritten
    /// field reloads the cached pages and lists whose boards hold it, as a deleted one does.
    case fieldBoards = "field_boards"
    /// The terms of a Property (the term list).
    case propertyTerms = "property_terms"
    /// The metadata boards a Source's page holds: its own, each Artifact's and each
    /// graph's. Moved when the Source's values change (the boards below inherit
    /// them) or when the Source changes type.
    case sourceBoards = "source_boards"
    /// What a Source holds: moved when an Artifact or an Evidence graph joins or
    /// leaves it, or an Artifact's file changes.
    case sourceHoldings = "source_holdings"
    /// A Source's words: its row, its Artifacts' labels, its credibility.
    case sourceRecords = "source_records"
}

/// One keyed read and the key ids (Evidence graphs, Sources for
/// `evidence_graphs`, `source_boards`, `source_holdings` and `source_records`, metadata fields for
/// `field_boards`, Properties for `property_terms`) it moved for, which a cache follows by its own key or by
/// the ids its value holds.
struct CatalogWriteEffectsRead: Sendable, Equatable {
    var read: CatalogRead
    var ids: [String]
}

/// An entity whose deleted ids a write reports. The raw values are Go's
/// `effects.DeletedEntities` wire keys (`WriteEffects.deleted`); a key this
/// build does not know is dropped when the effects are decoded.
enum CatalogDeletedEntity: String, Sendable, CaseIterable {
    /// Person, Event, Place and bridge handles.
    case handle = "canonical_entity"
    /// An Evidence graph.
    case evidenceGraph = "evidence_graph"
    /// A metadata field.
    case metadataField = "metadata_field"
    /// A Source.
    case source = "source"
    /// An Artifact.
    case artifact = "artifact"
    /// A Source note.
    case sourceNote = "source_note"
    /// An Observation.
    case observation = "observation"
    /// A Source type.
    case sourceType = "source_type"
}

/// The ids of one entity a write deleted.
struct CatalogWriteEffectsDeleted: Sendable, Equatable {
    var entity: CatalogDeletedEntity
    var ids: [String]
}

/// Handles and Sources a write reported. The session applies each cached
/// key's hidden policy to the reads the write moved (a visible key reloads, a
/// hidden one is marked stale), evicts the hidden keys of what `deleted`
/// names, and patches the rows whose last activity moved.
struct CatalogWriteEffects: Sendable, Equatable {
    var handles: [String] = []
    /// Evidence graphs whose loaded rows changed (graphcache drops each). A
    /// note, metadata, or credibility change is not in it; a credibility change
    /// names its Source in `reads` (`source_records`).
    var evidenceGraphs: [String] = []
    /// The subset of `evidenceGraphs` whose only change is Observation rows and
    /// their values, which the write's reply carries: the app patches those
    /// graphs (`CatalogMutation.wroteEvidenceGraph`) instead of reloading them.
    var patchedEvidenceGraphs: [String] = []
    /// Keyed partial reads this write moved, each with the key ids it moved
    /// them for: citation counts, citations by Artifact, graph progress, the graph
    /// list, Property terms and Source words.
    var reads: [CatalogWriteEffectsRead] = []
    /// Catalog-wide lists this write changed. A key that holds one follows it
    /// through its descriptor `refreshes`.
    var lists: Set<CatalogList> = []
    var structure = false
    var summaryHandles: [String] = []
    /// Handles whose last-updated time this write moved. The session patches
    /// those rows in the cached lists with `activity`; `touchedHandles` (detail
    /// pages) does not include them.
    var handleScopes: [String] = []
    /// Sources whose last-updated time this write moved. The session patches
    /// those rows in the cached Sources list with `activity`. Pages follow a
    /// Source's words through `reads` (`source_records`), not this scope.
    var sourceScopes: [String] = []
    /// Ids this write deleted, by entity. `apply` evicts the hidden keys whose
    /// descriptor's `deletedWith` names the entity; a page that shows a deleted id applies the
    /// effects with `apply(_:leavingPage:)` (`UnpromoteFlow.confirm(session:userID:leavingPage:announce:)`).
    var deleted: [CatalogWriteEffectsDeleted] = []
    /// The write's own audit revision and time; revision 0 when it recorded none.
    var activity = CatalogActivity()

    static let empty = CatalogWriteEffects()

    /// What two writes applied together report: every list unioned, each read's ids unioned, the
    /// later activity kept.
    func merged(with later: CatalogWriteEffects) -> CatalogWriteEffects {
        func union(_ a: [String], _ b: [String]) -> [String] {
            var seen = Set<String>()
            return (a + b).filter { seen.insert($0).inserted }
        }
        // Built field by field so each merge reads plainly. Every field has a default, so the compiler
        // does not force a new one in: `writeEffectsFieldSetIsPinned` fails until it is added here.
        return CatalogWriteEffects(
            handles: union(handles, later.handles),
            evidenceGraphs: union(evidenceGraphs, later.evidenceGraphs),
            // A merged apply carries one mutation, so no graph is patched: one write's
            // reload must not read as the other's patch.
            patchedEvidenceGraphs: [],
            reads: CatalogRead.allCases.compactMap { read in
                let ids = union(
                    reads.filter { $0.read == read }.flatMap(\.ids),
                    later.reads.filter { $0.read == read }.flatMap(\.ids)
                )
                return ids.isEmpty ? nil : CatalogWriteEffectsRead(read: read, ids: ids)
            },
            lists: lists.union(later.lists),
            structure: structure || later.structure,
            summaryHandles: union(summaryHandles, later.summaryHandles),
            handleScopes: union(handleScopes, later.handleScopes),
            sourceScopes: union(sourceScopes, later.sourceScopes),
            deleted: CatalogDeletedEntity.allCases.compactMap { entity in
                let ids = union(
                    deleted.filter { $0.entity == entity }.flatMap(\.ids),
                    later.deleted.filter { $0.entity == entity }.flatMap(\.ids)
                )
                return ids.isEmpty ? nil : CatalogWriteEffectsDeleted(entity: entity, ids: ids)
            },
            activity: later.activity.revision >= activity.revision ? later.activity : activity
        )
    }

    /// The handles this write deleted: the `canonical_entity` entry of `deleted`.
    var deletedHandles: [String] {
        deletedIDs(of: .handle)
    }

    /// The Evidence graphs to reload whole: `evidenceGraphs` without the patched ones, in order.
    var reloadedEvidenceGraphs: [String] {
        let patched = Set(patchedEvidenceGraphs)
        return evidenceGraphs.filter { !patched.contains($0) }
    }

    /// The ids this write deleted of one entity: that entity's entry of `deleted`.
    func deletedIDs(of entity: CatalogDeletedEntity) -> [String] {
        deleted.first { $0.entity == entity }?.ids ?? []
    }

    var touchedHandles: [String] {
        var seen = Set<String>()
        return (handles + summaryHandles).filter { seen.insert($0).inserted && !$0.isEmpty }
    }
}

/// Mutation kind for registry invalidation tags (no associated payload).
enum CatalogMutationKind: Hashable, Sendable {
    case changedSourceType
    case updatedMetadataField
    case wroteTypeSuggestions
    case changedCitationFormats

    /// The edits that change what a board shows beside its values: a type's
    /// suggestions, a field's label, a format's annotations. Every cache that
    /// holds a board follows this one set.
    static let boardVocabulary: Set<CatalogMutationKind> = [
        .changedSourceType, .updatedMetadataField,
        .wroteTypeSuggestions, .changedCitationFormats,
    ]
}

extension CatalogMutation {
    /// Kind tag for registry `invalidateOn` lookup. Nil for patch-only mutations.
    var invalidationKind: CatalogMutationKind? {
        switch self {
        case .updatedSource, .wroteSourcePage, .wroteEvidenceGraph, .createdSourceType, .updatedSourceType,
             .createdMetadataField:
            return nil
        case .changedSourceType:
            return .changedSourceType
        case .updatedMetadataField:
            return .updatedMetadataField
        case .wroteTypeSuggestions:
            return .wroteTypeSuggestions
        case .changedCitationFormats:
            return .changedCitationFormats
        }
    }

    /// Enriched Source to patch into the cached list row and page shell, if any.
    var patchedSource: CatalogSource? {
        switch self {
        case .updatedSource(let source), .changedSourceType(let source):
            return source
        default:
            return nil
        }
    }

    /// The Source type row to patch into the cached types list, if any.
    var patchedSourceType: CatalogSourceType? {
        switch self {
        case .createdSourceType(let type), .updatedSourceType(let type):
            return type
        default:
            return nil
        }
    }

    /// The metadata field row to patch into the cached fields list, if any.
    var patchedMetadataField: CatalogMetadataField? {
        switch self {
        case .createdMetadataField(let field), .updatedMetadataField(let field):
            return field
        default:
            return nil
        }
    }

    /// Whether the mutation creates the row it carries, so a list that lacks the row appends it.
    var createsRow: Bool {
        switch self {
        case .createdSourceType, .createdMetadataField:
            return true
        default:
            return false
        }
    }
}
