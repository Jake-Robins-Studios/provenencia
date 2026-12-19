import Foundation

/// Cache identity for one catalog read: its kind, project and the ids its
/// factory took. A new read adds a `Kind.Fixed` case, a factory and an arm on
/// `CatalogQueryKey.Kind.Fixed.descriptor`; a primary kind's list needs none (`Kind.conclusionList`).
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
        precondition(kind == .fixed(.citationsByArtifact), "\(kind) has no graph id")
        return ids[0]
    }
    /// The vocabulary kind of a `usedBy` key.
    var usedByKind: CatalogUsedByKind {
        precondition(kind == .fixed(.usedBy), "\(kind) has no used-by kind")
        guard let usedBy = CatalogUsedByKind(rawValue: ids[0]) else {
            preconditionFailure("\(ids[0]) is not a used-by kind")
        }
        return usedBy
    }
    /// The Artifact of a `citationsByArtifact` key.
    var citationArtifactId: String {
        precondition(kind == .fixed(.citationsByArtifact), "\(kind) has no Artifact id")
        return ids[1]
    }

    /// What a key reads. Each kind has one
    /// `CatalogQueryDescriptor` (`Kind.descriptor`).
    enum Kind: Hashable, Sendable, CaseIterable {
        case fixed(Fixed)
        /// The list of one primary kind's records.
        case conclusionList(EvidencePrimaryKind)

        /// The reads that are one per workspace, not one per primary kind.
        enum Fixed: Hashable, Sendable, CaseIterable {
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
            case conclusionDetail
            case personClaims
            case personFamily
            case personEvents
            case personRecordLinks
            case provenanceSheet
        }

        /// Both halves are compiler-listed, so no kind drops out of `CatalogQueryRegistry.invalidations(by:)`.
        static var allCases: [Kind] {
            Fixed.allCases.map(Kind.fixed) + EvidencePrimaryKind.allCases.map(Kind.conclusionList)
        }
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
            return .init(.fixed(.provenanceSheet), project, ["fields"] + kept.flatMap { [$0.ownerID, $0.propertyID] })
        case .derived(let personID, let kind):
            return .init(.fixed(.provenanceSheet), project, ["life", personID, kind.rawValue])
        }
    }

    /// The request of a `provenanceSheet` key, read back from its ids.
    var provenanceRequest: CatalogProvenanceRequest {
        precondition(kind == .fixed(.provenanceSheet), "\(kind) has no provenance request")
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

    static func sourcesList(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.sourcesList), project) }
    static func sourceTypesList(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.sourceTypesList), project) }
    static func metadataFieldsList(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.metadataFieldsList), project) }
    static func credibilityGradesList(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.credibilityGradesList), project) }
    static func sourceWorkspace(project: ProjectKey, sourceId: String) -> CatalogQueryKey {
        .init(.fixed(.sourceWorkspace), project, [sourceId])
    }
    /// One Evidence graph's rows: the canvas, the composer and Promote read it.
    static func evidenceGraph(project: ProjectKey, graphId: String) -> CatalogQueryKey {
        .init(.fixed(.evidenceGraph), project, [graphId])
    }
    /// One Evidence graph's card cells, by Subject id: the canvas and the composer read it.
    static func evidenceGraphPositions(project: ProjectKey, graphId: String) -> CatalogQueryKey {
        .init(.fixed(.evidenceGraphPositions), project, [graphId])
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
        .init(.fixed(.citationCounts), project, [graphId])
    }
    /// A type's suggested fields: one list per type.
    static func typeSuggestions(project: ProjectKey, typeId: String) -> CatalogQueryKey {
        .init(.fixed(.typeSuggestions), project, [typeId])
    }
    static func propertiesWorkspace(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.propertiesWorkspace), project) }
    /// The used-by counts of every row of one vocabulary kind, read apart from
    /// the rows so a write that moves a count reloads no vocabulary.
    static func usedBy(project: ProjectKey, kind: CatalogUsedByKind) -> CatalogQueryKey {
        .init(.fixed(.usedBy), project, [kind.rawValue])
    }
    static func connectRules(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.connectRules), project) }
    static func propertyTerms(project: ProjectKey, propertyId: String) -> CatalogQueryKey {
        .init(.fixed(.propertyTerms), project, [propertyId])
    }
    static func citationsByArtifact(project: ProjectKey, graphId: String, artifactId: String) -> CatalogQueryKey {
        .init(.fixed(.citationsByArtifact), project, [graphId, artifactId])
    }
    static func evidenceGraphProgress(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.evidenceGraphProgress), project) }
    /// Every Evidence graph of the project with its linked Artifact ids (S12-05).
    static func evidenceGraphsList(project: ProjectKey) -> CatalogQueryKey { .init(.fixed(.evidenceGraphsList), project) }
    /// Every summary of one primary kind, composed from the auto-reconciler cache.
    static func conclusionList(project: ProjectKey, kind: EvidencePrimaryKind) -> CatalogQueryKey {
        .init(.conclusionList(kind), project)
    }
    /// One handle's detail, any kind (S9-15), with its kind's summary (birth
    /// and death, an Event's subjects and title, a Place's names) read in the
    /// same call. Marked stale, not revalidated, while off screen.
    static func conclusionDetail(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.fixed(.conclusionDetail), project, [entityId])
    }
    /// One Person's accepted claims grouped by Source (S13-01), read for the
    /// Sources section. Marked stale, not revalidated, while off screen.
    static func personClaims(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.fixed(.personClaims), project, [entityId])
    }
    /// One Person's family units (S13-04), read for the Family section.
    /// Marked stale, not revalidated, while off screen.
    static func personFamily(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.fixed(.personFamily), project, [entityId])
    }
    /// One Person's timeline events (S13-05), read for the Timeline section.
    /// Marked stale, not revalidated, while off screen.
    static func personEvents(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.fixed(.personEvents), project, [entityId])
    }
    /// One Person's Evidence graphs and the lines between them (S13-27), read
    /// for the record links view. Marked stale, not revalidated, while off screen.
    static func personRecordLinks(project: ProjectKey, entityId: String) -> CatalogQueryKey {
        .init(.fixed(.personRecordLinks), project, [entityId])
    }
}

/// The four reads a placed Evidence graph is built from. The graph's content reads the rows,
/// the Subject types (`properties`) and the connect rules; the cells decide which cards are on the
/// canvas and where.
struct EvidenceGraphSnapshotKeys {
    let rows: CatalogQueryKey
    let positions: CatalogQueryKey
    let properties: CatalogQueryKey
    let rules: CatalogQueryKey

    init(project: ProjectKey, graphId: String) {
        rows = .evidenceGraph(project: project, graphId: graphId)
        positions = .evidenceGraphPositions(project: project, graphId: graphId)
        properties = WorkspaceSharedList.properties.key(project: project)
        rules = WorkspaceSharedList.connectRules.key(project: project)
    }

    var all: [CatalogQueryKey] { [rows, positions, properties, rules] }

    /// What the content snapshot depends on: not the cells, so a card move leaves it.
    var inputs: [DerivedInput] { [rows, properties, rules].map(DerivedInput.key) }

    /// The shared lists the cards are drawn from: with no Properties every card drops
    /// (`EvidenceGraphSnapshot.build` skips an untyped Subject), so the page waits for them.
    static let cardLists: [WorkspaceSharedList] = [.properties]
    /// The shared lists the graph's whole content is built from: the cards' lists and the connect
    /// rules. The graph and Promote read the same content. `properties` and `rules` above are
    /// these lists' keys.
    static let contentLists: [WorkspaceSharedList] = [.properties, .connectRules]
}
