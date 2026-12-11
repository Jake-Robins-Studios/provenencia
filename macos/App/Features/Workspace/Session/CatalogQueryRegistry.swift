import Foundation

/// One cache effect of a mutation. Keys carrying an id resolve to `allCached`
/// when the write names no single owner — a new metadata field belongs to every
/// cached Source page, not one of them.
enum CatalogQueryInvalidation: Hashable, Sendable {
    case key(CatalogQueryKey)
    case allCached(CatalogQueryKey.Kind)
}

/// What an invalidation does to a cached key that is not on screen.
enum CatalogHiddenPolicy: Sendable, Equatable {
    /// Reload now (the default).
    case revalidate
    /// Keep the old value and reload on the next `query`; nothing fetches now.
    case markStale
}

/// One catalog cache kind: its policies, how a mutation invalidates it, and
/// the in-place patches for lists and the Source page.
struct CatalogQueryDescriptor: Sendable {
    let kind: CatalogQueryKey.Kind
    let invalidateOn: Set<CatalogMutationKind>
    /// What an invalidated key that isn't on screen does when it reloads whole. The exception to
    /// cache rule 2 for lists and per-handle pages, so one trigger doesn't reload every list or
    /// page the researcher has opened. A `.run` refresh merges into a hidden key whatever this says.
    var whenHidden: CatalogHiddenPolicy = .revalidate
    /// The entity this kind's keys are deleted with, and the one the hidden-entity cap counts them
    /// under: its deletion evicts the hidden key (`apply`), and every key that names one counts
    /// toward `maxHiddenEntities` with it (`apply(location:)`). Its id is `entityId`.
    var deletedWith: CatalogDeletedEntity? = nil
    /// The id of the `deletedWith` entity a key of this kind belongs to: `ownId` unless a kind with
    /// two ids declares which one is the entity's. What the cap, the delete and the own-id
    /// refreshes (`applyHiddenPolicy(followsOwnId:)`) read, so no caller picks it by hand.
    var entityId: @Sendable (CatalogQueryKey) -> String? = { $0.ownId }
    /// Whether the hidden-entity cap counts this kind's keys, and `shownOrder` orders them.
    var countsTowardHiddenCap: Bool { deletedWith != nil }
    /// Nil when the kind names no mutation in `invalidateOn`.
    let invalidation: (@Sendable (ProjectKey, CatalogMutation) -> CatalogQueryInvalidation)?
    /// In-place updates run, in order, before invalidation. Empty for kinds
    /// that only reload.
    var patches: [CatalogQueryPatch] = []
    /// How a warmed key follows the ids of a write's effects: which slot, and
    /// whether it revalidates the key or reloads part of its value. Empty when
    /// this kind follows none.
    var refreshes: [CatalogQueryRefresh] = []
    /// Starts the typed load for this kind. Closed over `Value` by `make`.
    let warm: @MainActor @Sendable (WorkspaceSession, CatalogQueryKey) -> Void
}

extension CatalogQueryDescriptor {
    /// One factory per kind so the loader and the warm path share `Value`.
    /// `load` reads `key.project` and the key's ids; warm runs only from
    /// `key.kind.descriptor`, so the key is the kind's own.
    static func make<Value>(
        kind: CatalogQueryKey.Kind,
        invalidateOn: Set<CatalogMutationKind> = [],
        whenHidden: CatalogHiddenPolicy = .revalidate,
        deletedWith: CatalogDeletedEntity? = nil,
        entityId: (@Sendable (CatalogQueryKey) -> String?)? = nil,
        invalidation: (@Sendable (ProjectKey, CatalogMutation) -> CatalogQueryInvalidation)? = nil,
        patches: [CatalogQueryPatch] = [],
        refreshes: [CatalogQueryRefresh] = [],
        load: @escaping @Sendable (CatalogQueryKey, any GenealogyStore) async throws -> Value
    ) -> CatalogQueryDescriptor {
        precondition(
            invalidateOn.isEmpty == (invalidation == nil),
            "\(kind): a kind names mutations exactly when it says how they invalidate"
        )
        precondition(
            entityId == nil || deletedWith != nil,
            "\(kind): a kind names its entity's id only when it is deleted with one"
        )
        return CatalogQueryDescriptor(
            kind: kind,
            invalidateOn: invalidateOn,
            whenHidden: whenHidden,
            deletedWith: deletedWith,
            entityId: entityId ?? { $0.ownId },
            invalidation: invalidation,
            patches: patches,
            refreshes: refreshes,
            warm: { session, key in
                let store = session.store
                let _: QueryHandle<Value> = session.ensureQuery(key) {
                    try await load(key, store)
                }
            }
        )
    }
}

extension CatalogQueryDescriptor {
    /// A per-entity page key (the detail and the Person sections): it follows
    /// what its value was built from (`followsInputs`: handles, Evidence graphs
    /// and Sources) and its own handle, and is marked stale while off screen.
    static func entityPage<Value: CatalogPageValue>(
        kind: CatalogQueryKey.Kind,
        load: @escaping @Sendable (CatalogQueryKey, any GenealogyStore) async throws -> Value
    ) -> CatalogQueryDescriptor {
        .make(
            kind: kind,
            whenHidden: .markStale,
            deletedWith: .handle,
            refreshes: CatalogQueryRefresh.followsInputs(Value.self) + [
                // Kept beside `followsInputs`: a value's inputs are empty until it loads (FakeStore), so its own handle still reaches it.
                .applyHiddenPolicy(followsOwnId: .touchedHandles),
                .followsPropertyLabels,
            ],
            load: load
        )
    }
}

extension CatalogQueryDescriptor {
    /// A Conclusion list (Persons, Events, Places, Organizations): the whole read through
    /// `listConclusionSummaries` for the list's kind; a write's touched handles re-read and merged by
    /// list key, its activity moved forward, and a property-label change reloads it. A deleted
    /// handle leaves the list through the write's `deleted` ids with no read, and is not re-read
    /// (`.excluding`). Marked stale while off screen.
    static func conclusionList<List: ConclusionListKind>(
        list: List.Type
    ) -> CatalogQueryDescriptor {
        typealias Row = List.Row
        let primaryKind = List.primaryKind
        return .make(
            kind: .conclusionList(primaryKind),
            whenHidden: .markStale,
            patches: [
                .lastUpdated(CatalogListRows<Row>.self, follows: .handle),
                .deletedRows(CatalogListRows<Row>.self, of: .handle),
            ],
            refreshes: [
                .mergedRows(Row.self, follows: .excluding(.touchedHandles, .deleted(.handle))) { session, key, ids in
                    try await session.store.listConclusionSummaries(
                        projectDir: key.project.projectDir,
                        kind: primaryKind,
                        entityIDs: ids
                    ).compactMap { Row($0) }
                },
                .followsPropertyLabels,
            ],
            load: { key, store in
                CatalogListRows(
                    try await store.listConclusionSummaries(
                        projectDir: key.project.projectDir,
                        kind: primaryKind,
                        entityIDs: nil
                    ).compactMap { Row($0) }
                )
            }
        )
    }
}

/// Declarative catalog read loaders and mutation invalidation map.
struct CatalogQueryRegistry: Sendable {
    static let standard = CatalogQueryRegistry()

    /// Resolves cache effects from each kind's `invalidateOn` tags + mutation payload.
    func invalidations(by mutation: CatalogMutation, project: ProjectKey) -> [CatalogQueryInvalidation] {
        guard let mutationKind = mutation.invalidationKind else { return [] }
        return CatalogQueryKey.Kind.allCases.compactMap { kind in
            let descriptor = kind.descriptor
            guard descriptor.invalidateOn.contains(mutationKind),
                  let invalidation = descriptor.invalidation else { return nil }
            return invalidation(project, mutation)
        }
    }

    /// What an invalidated `key` does while off screen.
    func hiddenPolicy(_ key: CatalogQueryKey) -> CatalogHiddenPolicy {
        descriptor(for: key).whenHidden
    }

    /// The kind's descriptor. A kind whose arm reported a different kind cannot
    /// happen with the exhaustive switch; that is a programmer error.
    private func descriptor(for key: CatalogQueryKey) -> CatalogQueryDescriptor {
        let descriptor = key.kind.descriptor
        guard descriptor.kind == key.kind else {
            preconditionFailure("missing descriptor for \(key.kind)")
        }
        return descriptor
    }
}

extension CatalogQueryKey.Kind {
    /// A primary kind's list opens that kind's list type; every other read has its own arm.
    var descriptor: CatalogQueryDescriptor {
        switch self {
        case .fixed(let fixed): fixed.descriptor
        case .conclusionList(let kind): .conclusionList(list: kind.listKind)
        }
    }
}

extension CatalogQueryKey.Kind.Fixed {
    /// One arm owns this kind's policies and invalidation. Id-bearing kinds
    /// fall back to `allCached` when the mutation names no single owner.
    var descriptor: CatalogQueryDescriptor {
        switch self {
        case .sourcesList:
            // Work under a Source reports its activity in `WriteEffects`, which
            // patches the row through `lastUpdated`. An Artifact or a graph joining
            // or leaving a Source, or an Artifact's file changing, reports
            // `source_holdings`: the arm re-reads just that Source's row (its
            // `hasArtifact` and cover thumbnail) and merges it into the warmed
            // list. A Source create or copy reports `source_holdings` for the new
            // Source, so its row arrives by that one re-read. A Source delete reports
            // `deleted` and `source_holdings` for itself: `deletedRows` drops the row,
            // and the re-read skips the deleted id (`.excluding`), so nothing is read.
            // A rename reports no read the list follows, so `sourceRow()` patches it.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                patches: [
                    .lastUpdated([CatalogSource].self, follows: .source),
                    .sourceRow(),
                    .deletedRows([CatalogSource].self, of: .source),
                ],
                refreshes: [.merged(
                    follows: .excluding(.reads(.sourceHoldings), .deleted(.source)),
                    as: [CatalogSource].self,
                    read: { session, key, sourceId in
                        try await session.store.listSources(projectDir: key.project.projectDir, sourceIDs: [sourceId])
                    },
                    merge: { rows, sourceId, part in
                        rows.removeAll { $0.id == sourceId }
                        rows.append(contentsOf: part)
                    }
                )],
                load: { key, store in
                    return try await store.listSources(projectDir: key.project.projectDir)
                }
            )
        case .sourceTypesList:
            // A type create or edit reports `source_vocabulary`, which this key
            // follows. A type delete reports `deleted` and `metadata_field_usage`,
            // not `source_vocabulary`: it reaches this key only through
            // `deletedRows`, which drops the row. `usedBy` counts sources
            // per type: a Source create, delete or type change reports
            // `source_type_usage`, which restates the rows no type edit touched.
            return .make(
                kind: .fixed(self),
                patches: [
                    .deletedRows([CatalogSourceType].self, of: .sourceType),
                    .sourceTypeRow(),
                    .typeSuggestionCount(),
                ],
                refreshes: [
                    .applyHiddenPolicyOnAny(follows: .list(.sourceVocabulary)),
                    .applyHiddenPolicyOnAny(follows: .list(.sourceTypeUsage)),
                ],
                load: { key, store in
                    return try await store.listSourceTypes(projectDir: key.project.projectDir)
                }
            )
        case .metadataFieldsList:
            // A field write reports `source_vocabulary`, which this key does not follow: its own
            // row arrives with the mutation (`metadataFieldRow()`), and a field delete reports
            // `deleted`, which `deletedRows` drops with no read.
            // `usedBy` counts Sources, Artifacts, Evidence graphs and Citations
            // holding a value for the field and Source types naming it in a
            // citation format, and it gates Delete: a value created or released
            // on any of them reports `metadata_field_usage`, as does a Source type
            // delete or a citation format write. Only the
            // Metadata and Source type pages, the Source page and the Copy Source
            // sheet read it, so a hidden list is marked stale and reloads when
            // next shown.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                patches: [
                    .deletedRows([CatalogMetadataField].self, of: .metadataField),
                    .metadataFieldRow(),
                ],
                refreshes: [
                    .applyHiddenPolicyOnAny(follows: .list(.metadataFieldUsage)),
                ],
                load: { key, store in
                    return try await store.listMetadataFields(projectDir: key.project.projectDir)
                }
            )
        case .credibilityGradesList:
            // Seeded vocabulary with no CRUD surface, so nothing stales it.
            return .make(
                kind: .fixed(self),
                load: { key, store in
                    return try await store.listSourceCredibilityGrades(projectDir: key.project.projectDir)
                }
            )
        case .sourceWorkspace:
            // The page follows no vocabulary list: a type create, or a type
            // relabel, leaves it alone. What it holds is the metadata row set
            // the engine derives per source (suggestions ∪ values, each row
            // embedding its field), so a field relabel or delete, which a list
            // cannot tell from a field create, marks every visited page stale: a relabel
            // through `.updatedMetadataField`, a delete through the write's `deleted` entry,
            // for the pages whose board holds the field. A format
            // save (`.changedCitationFormats`) changes which fields a page needs, so
            // it marks every visited page stale the same way. An Artifact or a graph
            // joining or leaving the Source, or an Artifact's file changing, reports
            // `source_holdings` for it: the page on screen reloads, a hidden one goes stale.
            // A Source's metadata value write reports `inherited_values` for it, so the
            // cached Artifact and graph boards below it inherit the new value, and flag or unflag
            // a list field it now holds or lacks, the same way. The page's own writes
            // (a note, a credibility grade, an Artifact, a board) patch it through
            // `.wroteSourcePage` (`sourcePageWrite()`) with no reload; a deleted Artifact or note
            // leaves every cached page through the write's `deleted` ids (`deletedRows`), also with
            // no reload.
            return .make(
                kind: .fixed(self),
                invalidateOn: CatalogMutationKind.boardVocabulary,
                whenHidden: .markStale,
                deletedWith: .source,
                invalidation: { project, mutation in
                    switch mutation {
                    case .changedSourceType(let source):
                        return .key(.sourceWorkspace(project: project, sourceId: source.id))
                    default:
                        return .allCached(.fixed(.sourceWorkspace))
                    }
                },
                patches: [
                    .updatedSourceShell(),
                    .sourcePageWrite(),
                    .deletedRows(CatalogSourceWorkspace.self, of: .artifact),
                    .deletedRows(CatalogSourceWorkspace.self, of: .sourceNote),
                ],
                refreshes: [
                    .applyHiddenPolicy(followsOwnId: .reads(.sourceHoldings)),
                    .applyHiddenPolicy(followsOwnId: .reads(.inheritedValues)),
                    .applyHiddenPolicy(followsValue: .deleted(.metadataField)) { (value: CatalogSourceWorkspace) in
                        value.metadataFieldIds
                    },
                ],
                load: { key, store in
                    return try await store.getSourceWorkspace(projectDir: key.project.projectDir, sourceID: key.id)
                }
            )
        case .evidenceGraph:
            // Every write that moves a graph, Promote and a Source delete
            // included, names it in `WriteEffects.evidenceGraphs`. A write that moved it only
            // through Observation rows also names it in `patchedEvidenceGraphs` and carries
            // those rows (`.wroteEvidenceGraph`): the rows are patched with no reload
            // (`evidenceGraphWrite()`), and the memberships and Event titles are read again
            // (one part: a card footer and a Promote anchor title a handle, and Go titles an
            // Event from its rows), also when a write touches a member handle while the graph
            // is on screen: a hidden graph goes stale instead. Any other write
            // reloads the graph on screen; a visited graph that is hidden goes stale and
            // reloads when its canvas, composer or Promote is shown again. A deleted Observation
            // leaves the graph through the write's `deleted` ids (`deletedRows`), with the empty
            // `.wroteEvidenceGraph` naming the graph so none reloads.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                deletedWith: .evidenceGraph,
                patches: [
                    .evidenceGraphWrite(),
                    .deletedRows(EvidenceGraphRows.self, of: .observation),
                ],
                refreshes: [
                    .applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs),
                    .mergedPart(
                        follows: .anyOf([.patchedEvidenceGraphs, .touchedHandles]),
                        as: EvidenceGraphRows.self,
                        dependsOn: { session, key in
                            let value: EvidenceGraphRows? = session.queryHandle(key)?.value
                            return value.map { $0.inputs.handles.union([key.id]) }
                        },
                        hiddenRunsFor: { _, key in [key.id] },
                        read: { session, key in
                            try await EvidenceGraphTitles.read(
                                store: session.store,
                                projectDir: key.project.projectDir,
                                graphID: key.id
                            )
                        },
                        merge: { rows, titles in
                            rows.memberships = titles.memberships
                            rows.eventTitles = titles.eventTitles
                        }
                    ),
                ],
                load: { key, store in
                    async let subjects = store.listSubjects(
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                    async let positions = store.listSubjectPositions(
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                    async let observations = store.listObservationsByEvidenceGraph(
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                    async let titles = EvidenceGraphTitles.read(
                        store: store,
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                    return EvidenceGraphRows(
                        graphId: key.id,
                        subjects: try await subjects,
                        positions: try await positions,
                        observations: try await observations,
                        memberships: try await titles.memberships,
                        eventTitles: try await titles.eventTitles
                    )
                }
            )
        case .evidenceGraphPositions:
            // The cards' cells, apart from the rows so a move bumps nothing the card text
            // reads. A write that moves the graph reloads it, as for the rows; a move patches it.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                deletedWith: .evidenceGraph,
                refreshes: [.applyHiddenPolicy(followsOwnId: .reloadedEvidenceGraphs)],
                load: { key, store in
                    let rows = try await store.listSubjectPositions(
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                    return rows.cellsBySubject
                }
            )
        case .citationCounts:
            // Reloads follow the write's `citations` read for this key's graph.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                deletedWith: .evidenceGraph,
                refreshes: [.applyHiddenPolicy(followsOwnId: .reads(.citations))],
                load: { key, store in
                    return try await store.citationCountsByEvidenceGraph(
                        projectDir: key.project.projectDir,
                        graphID: key.id
                    )
                }
            )
        case .typeSuggestions:
            // Each suggestion embeds a full field row, so relabelling or
            // deleting a field reaches types the edit never named: the key
            // follows `source_vocabulary`. The join is not audited and reports
            // no effects, so a suggestion write carries its reply
            // (`.wroteTypeSuggestions`), which `typeSuggestions()` patches in:
            // no invalidation, and a type that is not on screen goes stale
            // rather than reloading.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                deletedWith: .sourceType,
                patches: [.typeSuggestions()],
                refreshes: [.applyHiddenPolicyOnAny(follows: .list(.sourceVocabulary))],
                load: { key, store in
                    return try await store.listTypeSuggestions(
                        projectDir: key.project.projectDir, typeID: key.id
                    )
                }
            )
        case .propertiesWorkspace:
            // The vocabulary and its bindings: it follows a label change and graph
            // structure. The Properties page's used-by counts are on
            // `.usedBy(kind: .property)`, so an Observation write reloads none of this.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                refreshes: [
                    .followsPropertyLabels,
                    .applyHiddenPolicyOnAny(follows: .structure),
                ],
                load: { key, store in
                    return try await store.getPropertiesWorkspace(projectDir: key.project.projectDir)
                }
            )
        case .usedBy:
            // One key per vocabulary kind (its raw value is the key's id), read only
            // while the page that shows the counts is: a hidden key goes stale. Each
            // kind follows its own usage list, so another kind's write leaves it settled.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                refreshes: CatalogUsedByKind.allCases.map { kind in
                    .applyHiddenPolicyOnAny(follows: .list(kind.usageList), where: { $0.kind == .fixed(.usedBy) && $0.usedByKind == kind })
                },
                load: { key, store in
                    return try await store.getUsedBy(projectDir: key.project.projectDir, kind: key.usedByKind)
                }
            )
        case .connectRules:
            // Seeded product matrix with no CRUD surface.
            return .make(
                kind: .fixed(self),
                load: { key, store in
                    return try await store.listConnectRules()
                }
            )
        case .propertyTerms:
            return .make(
                kind: .fixed(self),
                // A term write reports the `property_terms` read for its Property.
                // The rows hold no Property label, binding or type, so the key
                // follows no vocabulary list.
                refreshes: [.applyHiddenPolicy(followsOwnId: .reads(.propertyTerms))],
                load: { key, store in
                    return try await store.listPropertyTerms(
                        projectDir: key.project.projectDir,
                        propertyID: key.id
                    )
                }
            )
        case .citationsByArtifact:
            // Reloads follow the write's `citations` read for this key's graph, and
            // its `citation_boards` read: a value moved at any level of the graph.
            // Each Citation's row holds its board, so the edits that change a
            // board's labels, suggestions or annotations mark every cached list
            // stale (`CatalogMutationKind.boardVocabulary`); a field delete marks the lists
            // whose Citations' boards hold the field stale, through the write's `deleted` entry.
            return .make(
                kind: .fixed(self),
                invalidateOn: CatalogMutationKind.boardVocabulary,
                whenHidden: .markStale,
                deletedWith: .evidenceGraph,
                entityId: { $0.citationGraphId },
                invalidation: { _, _ in .allCached(.fixed(.citationsByArtifact)) },
                refreshes: [
                    .applyHiddenPolicy(followsOwnId: .reads(.citations)),
                    .applyHiddenPolicy(followsOwnId: .reads(.citationBoards)),
                    .applyHiddenPolicy(followsValue: .deleted(.metadataField)) { (rows: [CatalogListedCitation]) in
                        Set(rows.flatMap(\.metadata).map(\.id))
                    },
                ],
                load: { key, store in
                    return try await store.listCitationsByArtifact(
                        projectDir: key.project.projectDir,
                        graphID: key.citationGraphId,
                        artifactID: key.citationArtifactId
                    )
                }
            )
        case .evidenceGraphProgress:
            // A write re-reads the counts of the graphs it names and merges them
            // into the warmed map (`.merged`); it does not restale the
            // project-wide map (or sourcesList). It keeps merging while hidden.
            return .make(
                kind: .fixed(self),
                refreshes: [.merged(
                    follows: .reads(.evidenceGraphProgress),
                    as: [String: EvidenceGraphProgress].self,
                    read: { session, key, graphId in
                        try await session.store.getEvidenceGraphProgress(
                            projectDir: key.project.projectDir,
                            graphID: graphId
                        )
                    },
                    merge: { map, graphId, one in
                        if one.isZero {
                            map.removeValue(forKey: graphId)
                        } else {
                            map[graphId] = one
                        }
                    }
                )],
                load: { key, store in
                    let rows = try await store.listEvidenceGraphProgress(projectDir: key.project.projectDir)
                    var map: [String: EvidenceGraphProgress] = [:]
                    for row in rows {
                        map[row.graphId] = row
                    }
                    return map
                }
            )
        case .evidenceGraphsList:
            // Graph and link writes report the `evidence_graphs` read for their
            // Source (`WriteEffects.reads`), and the arm re-reads that Source's
            // graphs and merges them into the warmed list; `deleteSource` reports
            // it for the deleted Source too. A hidden list merges too; a whole reload of a hidden list waits
            // until it is shown.
            return .make(
                kind: .fixed(self),
                whenHidden: .markStale,
                refreshes: [.merged(
                    follows: .reads(.evidenceGraphs),
                    as: [CatalogEvidenceGraph].self,
                    read: { session, key, sourceId in
                        try await session.store.listEvidenceGraphs(
                            projectDir: key.project.projectDir,
                            sourceID: sourceId
                        )
                    },
                    merge: { rows, sourceId, part in
                        rows.removeAll { $0.sourceID == sourceId }
                        rows.append(contentsOf: part)
                    },
                    afterMerge: { session, _, parts, previous in
                        session.spliceEvidenceGraphIndex(parts, previousRevision: previous)
                    }
                )],
                load: { key, store in
                    return try await store.listEvidenceGraphs(projectDir: key.project.projectDir, sourceID: nil)
                }
            )
        case .conclusionDetail:
            // A rename, a credibility change or a Citation or Artifact label fix
            // reaches the counts and states, the Gallery captions and the
            // viewer's record row through the Sources and graphs its records cite.
            return .entityPage(kind: .fixed(self)) { (key, store) -> CatalogConclusionDetail in
                try await store.getConclusionDetail(projectDir: key.project.projectDir, entityID: key.id)
            }
        case .personClaims:
            // A Person's claims by Source (S13-01): its graphs and Sources, and
            // its own handle.
            return .entityPage(kind: .fixed(self)) { (key, store) -> CatalogPersonClaims in
                try await store.listPersonClaims(projectDir: key.project.projectDir, entityID: key.id)
            }
        case .personFamily:
            // A Person's family units (S13-04): the relatives and the events
            // the read was built from, and its own handle (a newly filed
            // relative names the Person).
            return .entityPage(kind: .fixed(self)) { (key, store) -> CatalogPersonFamily in
                try await store.getPersonFamily(projectDir: key.project.projectDir, entityID: key.id)
            }
        case .personEvents:
            // A Person's timeline (S13-05): the events and co-participants the
            // read was built from, and its own handle.
            return .entityPage(kind: .fixed(self)) { (key, store) -> CatalogPersonTimeline in
                try await store.listPersonEvents(projectDir: key.project.projectDir, entityID: key.id)
            }
        case .personRecordLinks:
            // A Person's Evidence graphs and the lines between them (S13-27):
            // the graphs and Sources the read was built from, and its own handle.
            return .entityPage(kind: .fixed(self)) { (key, store) -> CatalogPersonRecordLinks in
                try await store.getPersonRecordLinks(projectDir: key.project.projectDir, entityID: key.id)
            }
        case .provenanceSheet:
            // A provenance sheet's records and their citations, held only while
            // the sheet is shown; a write that reaches its Sources, graphs or
            // handles while it is open reloads it.
            return .make(
                kind: .fixed(self),
                refreshes: CatalogQueryRefresh.followsInputs(CatalogProvenanceSheetRead.self),
                load: { key, store in
                    try await store.getProvenanceRecords(projectDir: key.project.projectDir, request: key.provenanceRequest)
                }
            )
        }
    }
}
