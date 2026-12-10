import Foundation

/// Cache identity for one catalog read: its kind, project and the ids its
/// factory took. New workspace places add a `Kind` case, a factory and an arm
/// on `CatalogQueryKey.Kind.descriptor`.
struct CatalogQueryKey: Hashable, Sendable {
    let kind: Kind
    let project: ProjectKey
    /// The ids the read takes, in its factory's argument order; empty for a
    /// catalog-wide read.
    let ids: [String]

    private init(_ kind: Kind, _ project: ProjectKey, _ ids: [String] = []) {
        self.kind = kind
        self.project = project
        self.ids = ids
    }

    /// The key's single id, when it has exactly one.
    var ownId: String? { ids.count == 1 ? ids[0] : nil }

    /// `ownId`, for a loader of a kind that always has exactly one id; a
    /// programming error otherwise.
    var id: String {
        precondition(ids.count == 1, "\(kind) has \(ids.count) ids")
        return ids[0]
    }

    /// The graph of a `citationsByArtifact` key.
    var citationGraphId: String {
        precondition(kind == .citationsByArtifact, "\(kind) has no graph id")
        return ids[0]
    }
    /// The vocabulary kind of a `usedBy` key.
    var usedByKind: CatalogUsedByKind {
        precondition(kind == .usedBy, "\(kind) has no used-by kind")
        guard let usedBy = CatalogUsedByKind(rawValue: ids[0]) else {
            preconditionFailure("\(ids[0]) is not a used-by kind")
        }
        return usedBy
    }
    /// The Artifact of a `citationsByArtifact` key.
    var citationArtifactId: String {
        precondition(kind == .citationsByArtifact, "\(kind) has no Artifact id")
        return ids[1]
    }

    /// What a key reads. Each kind has one
    /// `CatalogQueryDescriptor` (`Kind.descriptor`).
    enum Kind: Hashable, Sendable, CaseIterable {
        case sourcesList
        case sourceTypesList
        case metadataFieldsList
        case credibilityGradesList
        case sourceWorkspace
        case evidenceGraph
        case evidenceGraphPositions
        case citationCounts
        case typeSuggestions
        case propertiesWorkspace
        case usedBy
        case connectRules
        case propertyTerms
        case citationsByArtifact
        case evidenceGraphProgress
        case evidenceGraphsList
        case personsList
        case eventsList
        case placesList
        case organizationsList
        case conclusionDetail
        case personClaims
        case personFamily
        case personEvents
        case personRecordLinks
        case provenanceSheet
    }

    /// The records a provenance sheet shows, for its row's request, held only
    /// while the sheet is shown (`WorkspaceSession.release`). The ids start with
    /// a tag: `["fields", owner, property, …]` (pairs in the row's order, a pair
    /// with an empty id dropped, a repeat removed) or `["life", person, kind]`.
    static func provenanceSheet(project: ProjectKey, request: CatalogProvenanceRequest) -> CatalogQueryKey {
        switch request {
        case .fields(let pairs):
            var seen: Set<CatalogProvenancePair> = []
            let kept = pairs.filter { !$0.ownerID.isEmpty && !$0.propertyID.isEmpty && seen.insert($0).inserted }
            return .init(.provenanceSheet, project, ["fields"] + kept.flatMap { [$0.ownerID, $0.propertyID] })
        case .derived(let personID, let kind):
            return .init(.provenanceSheet, project, ["life", personID, kind.rawValue])
        }
    }

    /// The request of a `provenanceSheet` key, read back from its ids.
    var provenanceRequest: CatalogProvenanceRequest {
        precondition(kind == .provenanceSheet, "\(kind) has no provenance request")
        if ids[0] == "life" {
            guard let row = CatalogDerivedRowKind(rawValue: ids[2]) else {
                preconditionFailure("\(ids[2]) is not a life row kind")
            }
            return .derived(personID: ids[1], kind: row)
        }
        var pairs: [CatalogProvenancePair] = []
        var index = 1
        while index + 1 < ids.count {
            pairs.append(CatalogProvenancePair(ownerID: ids[index], propertyID: ids[index + 1]))
            index += 2
        }
        return .fields(pairs)
    }

    static func sourcesList(project: ProjectKey) -> CatalogQueryKey { .init(.sourcesList, project) }
    static func sourceTypesList(project: ProjectKey) -> CatalogQueryKey { .init(.sourceTypesList, project) }
    static func metadataFieldsList(project: ProjectKey) -> CatalogQueryKey { .init(.metadataFieldsList, project) }
    static func credibilityGradesList(project: ProjectKey) -> CatalogQueryKey { .init(.credibilityGradesList, project) }
    static func sourceWorkspace(project: ProjectKey, sourceId: String) -> CatalogQueryKey {
        .init(.sourceWorkspace, project, [sourceId])
    }
    /// One Evidence graph's rows: the canvas, the composer and Promote read it.
    static func evidenceGraph(project: ProjectKey, graphId: String) -> CatalogQueryKey {
        .init(.evidenceGraph, project, [graphId])
    }
    /// One Evidence graph's card cells, by Subject id: the canvas and the composer read it.
    static func evidenceGraphPositions(project: ProjectKey, graphId: String) -> CatalogQueryKey {
        .init(.evidenceGraphPositions, project, [graphId])
    }
    /// What a placed graph reads: its rows, its cells, the Subject types and the connect rules.
    static func placedEvidenceGraphKeys(project: ProjectKey, graphId: String) -> [CatalogQueryKey] {
        EvidenceGraphSnapshotKeys(project: project, graphId: graphId).all
    }
    /// The Citation list of the Artifact a graph or composer entry shows: visible while that place is
    /// shown, so a write refreshes it. Nothing for an entry with no `artifactId`.
    static func shownArtifactCitationKeys(project: ProjectKey, location: WorkspaceLocation) -> [CatalogQueryKey] {
        guard let graphId = location.graphId,
              let artifactId = location.artifactId, !artifactId.isEmpty
        else { return [] }
        return [.citationsByArtifact(project: project, graphId: graphId, artifactId: artifactId)]
    }
    static func citationCounts(project: ProjectKey, graphId: String) -> CatalogQueryKey {
        .init(.citationCounts, project, [graphId])
    }
    /// A type's suggested fields: one list per type.
    static func typeSuggestions(project: ProjectKey, typeId: String) -> CatalogQueryKey {
        .init(.typeSuggestions, project, [typeId])
    }
    static func propertiesWorkspace(project: ProjectKey) -> CatalogQueryKey { .init(.propertiesWorkspace, project) }
    /// The used-by counts of every row of one vocabulary kind, read apart from
    /// the rows so a write that moves a count reloads no vocabulary.
    static func usedBy(project: ProjectKey, kind: CatalogUsedByKind) -> CatalogQueryKey {
        .init(.usedBy, project, [kind.rawValue])
    }
    static func connectRules(project: ProjectKey) -> CatalogQueryKey { .init(.connectRules, project) }
    static func propertyTerms(project: ProjectKey, propertyId: String) -> CatalogQueryKey {
        .init(.propertyTerms, project, [propertyId])
    }
    static func citationsByArtifact(project: ProjectKey, graphId: String, artifactId: String) -> CatalogQueryKey {
        .init(.citationsByArtifact, project, [graphId, artifactId])
    }
    static func evidenceGraphProgress(project: ProjectKey) -> CatalogQueryKey { .init(.evidenceGraphProgress, project) }
    /// Every Evidence graph of the project with its linked Artifact ids (S12-05).
    static func evidenceGraphsList(project: ProjectKey) -> CatalogQueryKey { .init(.evidenceGraphsList, project) }
    /// Every Person summary, composed from the auto-reconciler cache (S9-07).
    static func personsList(project: ProjectKey) -> CatalogQueryKey { .init(.personsList, project) }
    /// Every Event summary, composed from the auto-reconciler cache (S9-22).
    static func eventsList(project: ProjectKey) -> CatalogQueryKey { .init(.eventsList, project) }
    /// Every Place summary, composed from the auto-reconciler cache (S9-25).
    static func placesList(project: ProjectKey) -> CatalogQueryKey { .init(.placesList, project) }
    /// Every Organization summary, composed from the auto-reconciler cache.
    static func organizationsList(project: ProjectKey) -> CatalogQueryKey { .init(.organizationsList, project) }
    /// One handle's detail, any kind (S9-15), with its kind's summary (birth
    /// and death, an Event's subjects and title, a Place's names) read in the
    /// same call. Marked stale, not revalidated, while off screen.
    static func conclusionDetail(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.conclusionDetail, project, [entityId])
    }
    /// One Person's accepted claims grouped by Source (S13-01), read for the
    /// Sources section. Marked stale, not revalidated, while off screen.
    static func personClaims(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.personClaims, project, [entityId])
    }
    /// One Person's family units (S13-04), read for the Family section.
    /// Marked stale, not revalidated, while off screen.
    static func personFamily(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.personFamily, project, [entityId])
    }
    /// One Person's timeline events (S13-05), read for the Timeline section.
    /// Marked stale, not revalidated, while off screen.
    static func personEvents(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.personEvents, project, [entityId])
    }
    /// One Person's Evidence graphs and the lines between them (S13-27), read
    /// for the record links view. Marked stale, not revalidated, while off screen.
    static func personRecordLinks(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.personRecordLinks, project, [entityId])
    }
}

/// The four reads a placed Evidence graph is built from. The graph's content reads the rows,
/// the Subject types (`properties`) and the connect rules; the placed snapshot adds the cells.
struct EvidenceGraphSnapshotKeys {
    let rows: CatalogQueryKey
    let positions: CatalogQueryKey
    let properties: CatalogQueryKey
    let rules: CatalogQueryKey

    init(project: ProjectKey, graphId: String) {
        rows = .evidenceGraph(project: project, graphId: graphId)
        positions = .evidenceGraphPositions(project: project, graphId: graphId)
        properties = .propertiesWorkspace(project: project)
        rules = .connectRules(project: project)
    }

    var all: [CatalogQueryKey] { [rows, positions, properties, rules] }

    /// What the content snapshot depends on: not the cells, so a card move leaves it.
    var inputs: [DerivedInput] { [rows, properties, rules].map(DerivedInput.key) }
}
