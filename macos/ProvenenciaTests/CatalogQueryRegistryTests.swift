import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized)
@MainActor
struct CatalogQueryRegistryTests {
    private let projectDir = "/tmp/catalog-query-registry.provenencia"
    private let author = catalogMetadataField("f1", label: "Author")

    /// The Conclusion list kinds; every test that names them all reads this.
    private static let conclusionListKinds: [CatalogQueryKey.Kind] = [
        .conclusionList(.person), .conclusionList(.event), .conclusionList(.place), .conclusionList(.organization),
    ]

    private func conclusionListKeys(_ project: ProjectKey) -> [CatalogQueryKey] {
        [.conclusionList(project: project, kind: .person), .conclusionList(project: project, kind: .event), .conclusionList(project: project, kind: .place),
         .conclusionList(project: project, kind: .organization)]
    }

    private func makeSession(store: FakeStore = FakeStore()) -> WorkspaceSession {
        WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
    }

    /// Seeds the `CIT-1` Citation on `art-0` and returns the warmed Citation list of that artifact.
    private func warmedCitationList(_ session: WorkspaceSession, _ store: FakeStore) async -> QueryHandle<[CatalogListedCitation]> {
        store.citationsByID["c1"] = CatalogCitation(
            id: "c1", ref: "CIT-1", artifactID: "art-0", locatorJSON: "{}", transcription: "", description: "",
            transcriptionUncertain: false, transcriptionNote: ""
        )
        let list: QueryHandle<[CatalogListedCitation]> = session.query(
            .citationsByArtifact(project: session.projectKey, graphId: "g1", artifactId: "art-0")
        )
        await waitForQuery(list)
        return list
    }

    private func seedStore(_ store: FakeStore) {
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
        ]
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t1", key: "book", origin: "user", label: "Book", description: ""),
        ]
        store.fieldsByProject[projectDir] = [
            CatalogMetadataField(
                id: "f1", key: "author", origin: "user", label: "Author", dataType: "text", description: ""
            ),
        ]
        store.suggestionsByType = ["t1": [
            CatalogTypeSuggestion(
                field: CatalogMetadataField(
                    id: "f1", key: "author", origin: "user", label: "Author", dataType: "text", description: ""
                ),
                sortOrder: 0
            ),
        ]]
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: "g1", ref: "GPH-1", sourceID: "s1", name: "Default", description: "", artifactIDs: ["art-0"]
            ),
        ]
    }

    @Test func registryLoadsEveryKey() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey

        let sourcesHandle: QueryHandle<[CatalogSource]> = session.query(
            CatalogQueryKey.sourcesList(project: project)
        )
        let typesHandle: QueryHandle<[CatalogSourceType]> = session.query(
            CatalogQueryKey.sourceTypesList(project: project)
        )
        let fieldsHandle: QueryHandle<[CatalogMetadataField]> = session.query(
            CatalogQueryKey.metadataFieldsList(project: project)
        )
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace> = session.query(
            CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        )
        let suggestionsHandle: QueryHandle<[CatalogTypeSuggestion]> = session.query(
            CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        )

        await waitForQuery(sourcesHandle)
        await waitForQuery(typesHandle)
        await waitForQuery(fieldsHandle)
        await waitForQuery(workspaceHandle)
        await waitForQuery(suggestionsHandle)

        #expect(sourcesHandle.value?.first?.title == "Alpha")
        #expect(typesHandle.value?.first?.label == "Book")
        #expect(fieldsHandle.value?.first?.label == "Author")
        #expect(workspaceHandle.value?.source.id == "s1")
        #expect(suggestionsHandle.value?.count == 1)
    }

    @Test func citationCountsLoadByEvidenceGraph() async {
        let store = FakeStore()
        seedStore(store)
        store.artifactsBySource["s1"] = [
            CatalogArtifact(
                id: "art-0",
                ref: "ART-0",
                sourceID: "s1",
                fileID: "file-0",
                label: "Scan 1",
                description: ""
            ),
            CatalogArtifact(
                id: "art-1",
                ref: "ART-1",
                sourceID: "s1",
                fileID: "file-1",
                label: "Scan 2",
                description: ""
            ),
        ]
        store.citationsByID["cit-1"] = CatalogCitation(
            id: "cit-1",
            ref: "CIT-1",
            artifactID: "art-0",
            locatorJSON: "{}",
            transcription: "",
            description: "",
            transcriptionUncertain: false,
            transcriptionNote: ""
        )
        store.citationsByID["cit-2"] = CatalogCitation(
            id: "cit-2",
            ref: "CIT-2",
            artifactID: "art-0",
            locatorJSON: "{}",
            transcription: "",
            description: "",
            transcriptionUncertain: false,
            transcriptionNote: ""
        )
        let session = makeSession(store: store)
        let handle: QueryHandle<[String: Int]> = session.query(
            CatalogQueryKey.citationCounts(project: session.projectKey, graphId: "g1")
        )
        await waitForQuery(handle)
        #expect(handle.value?["art-0"] == 2)
        #expect(handle.value?["art-1"] == nil)
    }

    @Test func evidenceGraphProgressLoadsMap() async {
        let store = FakeStore()
        seedStore(store)
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 12, observationCount: 48
        )
        let session = makeSession(store: store)
        let handle: QueryHandle<[String: EvidenceGraphProgress]> = session.query(
            CatalogQueryKey.evidenceGraphProgress(project: session.projectKey)
        )
        await waitForQuery(handle)
        #expect(handle.value?["g-1"]?.subjectCount == 12)
        #expect(handle.value?["g-1"]?.observationCount == 48)
        #expect(handle.value?["s1"] == nil)
    }

    @Test func connectRulesLoadFromStore() async {
        let store = FakeStore()
        store.connectRules = CatalogConnectRule.productMatrix
        let session = makeSession(store: store)
        let handle: QueryHandle<[CatalogConnectRule]> = session.query(
            CatalogQueryKey.connectRules(project: session.projectKey)
        )
        await waitForQuery(handle)
        #expect(handle.value?.isEmpty == false)
    }

    @Test func applyCreatedPropertyTermReloadsTerms() async {
        let store = FakeStore()
        store.propertyTermsByProperty["p1"] = [
            CatalogPropertyTerm(
                id: "t1",
                propertyID: "p1",
                key: "witness",
                origin: "provenencia",
                label: "Witness",
                description: ""
            ),
        ]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.propertyTerms(project: session.projectKey, propertyId: "p1")
        let handle: QueryHandle<[CatalogPropertyTerm]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.count == 1)

        store.propertyTermsByProperty["p1"]?.append(
            CatalogPropertyTerm(
                id: "t2",
                propertyID: "p1",
                key: "neighbor",
                origin: "user",
                label: "Neighbor",
                description: ""
            )
        )
        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: ["p1"])]))
        await waitForQuery(handle)
        #expect(handle.value?.count == 2)
    }

    @Test func citationsByArtifactLoadsListedRows() async {
        let store = FakeStore()
        store.citationsByID["cit-1"] = CatalogCitation(
            id: "cit-1",
            ref: "CIT-1",
            artifactID: "art-0",
            locatorJSON: "{}",
            transcription: "",
            description: "",
            transcriptionUncertain: false,
            transcriptionNote: ""
        )
        let session = makeSession(store: store)
        let handle: QueryHandle<[CatalogListedCitation]> = session.query(
            CatalogQueryKey.citationsByArtifact(project: session.projectKey, graphId: "g1", artifactId: "art-0")
        )
        await waitForQuery(handle)
        #expect(handle.value?.map(\.id) == ["cit-1"])
    }

    /// The composer place warms the field list its metadata sheet offers (S15-56 D-8).
    @Test func composerWarmsMetadataFields() {
        let project = ProjectKey(projectDir: projectDir)
        let location = WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g1", subjectId: "sub-1",
            artifactId: "art-0", sourceSurface: .citationComposer
        )
        let keys = PlaceRegistry.standard.resolve(location, project: project)?.queryKeys ?? []
        #expect(keys.contains(.metadataFieldsList(project: project)))
        #expect(keys.contains(.citationsByArtifact(project: project, graphId: "g1", artifactId: "art-0")))
    }

    /// D-5: a `citation_boards` read revalidates the graph's Citation lists and never a count key.
    @Test func citationBoardsReloadCitationList() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let listKey = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "art-0")
        let otherGraph = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g2", artifactId: "art-0")
        let countsKey = CatalogQueryKey.citationCounts(project: project, graphId: "g1")
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g1", subjectId: "sub-1",
            artifactId: "art-0", sourceSurface: .citationComposer
        ))
        let list: QueryHandle<[CatalogListedCitation]> = session.query(listKey)
        let other: QueryHandle<[CatalogListedCitation]> = session.query(otherGraph)
        let counts: QueryHandle<[String: Int]> = session.query(countsKey)
        await waitForQuery(list)
        await waitForQuery(other)
        await waitForQuery(counts)

        let effects = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .citationBoards, ids: ["g1"])])
        let keys = session.revalidatedKeys(for: effects)
        #expect(keys.contains(listKey))
        #expect(!keys.contains(otherGraph))
        #expect(!keys.contains(countsKey))
        #expect(CatalogQueryKey.Kind.fixed(.citationCounts).descriptor.refreshes.map(\.follows) == [.reads(.citations)])
    }

    /// D-17: the edits that change a board's labels, suggestions or annotations mark a hidden
    /// Citation list stale.
    @Test func boardVocabularyStalesCitationLists() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let listKey = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "art-0")
        let list: QueryHandle<[CatalogListedCitation]> = session.query(listKey)
        await waitForQuery(list)

        for mutation: CatalogMutation in [
            .changedCitationFormats(typeId: "t1"),
            .wroteTypeSuggestions(typeId: "t1", edit: CatalogTypeSuggestionEdit(suggestions: [], suggestedFieldCount: 0)),
        ] {
            #expect(session.registry.invalidations(by: mutation).contains(.fixed(.citationsByArtifact)))
            session.apply(mutation)
            await session.settleWrites()
            #expect(list.isStale, "\(mutation)")
            let _: QueryHandle<[CatalogListedCitation]> = session.query(listKey)
            await waitForQuery(list)
        }
        #expect(CatalogMutationKind.boardVocabulary == [.wroteTypeSuggestions, .changedCitationFormats])
    }

    @Test func evidenceGraphLoadsPlacedPrimaries() async {
        let store = FakeStore()
        seedStore(store)
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person",
                key: "person",
                origin: "provenencia",
                label: "Person",
                description: "",
                refPrefix: "PER",
                candidateRefPrefix: "CPR"
            ),
            CatalogSubjectType(
                id: "type-location",
                key: "location",
                origin: "provenencia",
                label: "Location",
                description: "",
                refPrefix: "LOC",
                candidateRefPrefix: "CLO"
            ),
        ]
        store.subjectsByGraph["g-1"] = [
            CatalogSubject(
                id: "sub-1",
                ref: "CPR-1",
                sourceID: "s1",
                subjectTypeID: "type-person",
                label: "Alice",
                description: ""
            ),
            CatalogSubject(
                id: "sub-bridge",
                ref: "CLO-1",
                sourceID: "s1",
                subjectTypeID: "type-location",
                label: "Somewhere",
                description: ""
            ),
        ]
        store.subjectPositionsBySubject["sub-1"] = CatalogSubjectPosition(
            subjectID: "sub-1",
            gridX: 2,
            gridY: 3
        )
        store.subjectPositionsBySubject["sub-bridge"] = CatalogSubjectPosition(
            subjectID: "sub-bridge",
            gridX: 4,
            gridY: 5
        )

        let session = makeSession(store: store)
        let handle: QueryHandle<EvidenceGraphRows> = session.query(
            CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: "g-1")
        )
        await waitForQuery(handle)

        #expect(handle.value?.graphId == "g-1")
        #expect(handle.value?.subjects.count == 2)
        #expect(handle.value?.subjects.map(\.id).sorted() == ["sub-1", "sub-bridge"])
        let cellsKey = CatalogQueryKey.evidenceGraphPositions(project: session.projectKey, graphId: "g-1")
        let cells: QueryHandle<[String: CatalogGridCell]> = session.query(cellsKey)
        await waitForQuery(cells)
        #expect(cells.value?["sub-1"]?.gridX == 2)
        let snapshot = EvidenceGraphSnapshot.build(
            rows: handle.value ?? EvidenceGraphRows(graphId: "g-1"),
            types: store.subjectTypesByProject[projectDir] ?? [],
            rules: CatalogConnectRule.productMatrix
        )
        #expect(snapshot.subjects.count == 1)
        #expect(snapshot.subjects.first?.kind == .person)
        #expect(snapshot.bridges.count == 1)
        #expect(snapshot.bridges.first?.kind == .location)
        #expect(snapshot.subjects.first?.membership == nil)
    }

    @Test func evidenceGraphLoadsMembershipOfPromotedSubjects() async throws {
        let store = FakeStore()
        seedStore(store)
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person", key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        store.subjectsByGraph["g-1"] = [
            CatalogSubject(id: "sub-1", ref: "CPR-1", sourceID: "s1", subjectTypeID: "type-person", label: "Alice", description: ""),
            CatalogSubject(id: "sub-2", ref: "CPR-2", sourceID: "s1", subjectTypeID: "type-person", label: "Bob", description: ""),
        ]
        for (id, x) in [("sub-1", Int64(1)), ("sub-2", Int64(4))] {
            store.subjectPositionsBySubject[id] = CatalogSubjectPosition(subjectID: id, gridX: x, gridY: 1)
        }
        let promoted = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")

        let session = makeSession(store: store)
        let handle: QueryHandle<EvidenceGraphRows> = session.query(
            CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: "g-1")
        )
        await waitForQuery(handle)

        #expect(handle.value?.memberships.map(\.subjectID) == ["sub-1"])
        let snapshot = EvidenceGraphSnapshot.build(
            rows: handle.value ?? EvidenceGraphRows(graphId: "g-1"),
            types: store.subjectTypesByProject[projectDir] ?? [],
            rules: []
        )
        let alice = snapshot.subjects.first { $0.id == "sub-1" }
        let bob = snapshot.subjects.first { $0.id == "sub-2" }
        #expect(alice?.membership?.entity.ref == promoted.entity.ref)
        #expect(alice?.membership?.kind == "person")
        #expect(alice?.membership?.claimID == promoted.claim.id)
        #expect(bob != nil && bob?.membership == nil)
    }

    @Test func personsListLoadsSummariesOfPromotedPersons() async throws {
        let store = FakeStore()
        seedStore(store)
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person", key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        store.subjectsByGraph["g-1"] = [
            CatalogSubject(id: "sub-1", ref: "CPR-1", sourceID: "s1", subjectTypeID: "type-person", label: "", description: ""),
            CatalogSubject(id: "sub-2", ref: "CPR-2", sourceID: "s1", subjectTypeID: "type-person", label: "", description: ""),
        ]
        let james = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")
        let bare = store.seedPromotion(projectDir: projectDir, subjectID: "sub-2")
        let jamesName = CatalogNameValue(
            form: "James Robins", parts: [part("James", "given"), part("Robins", "surname")]
        )
        store.seededConclusionSummaries[.person] = [
            .person(CatalogPersonSummary(entity: james.entity, name: jamesName, nameValueCount: 1, titleSource: .name)),
            .person(CatalogPersonSummary(entity: bare.entity, name: nil, nameValueCount: 0)),
        ]

        let session = makeSession(store: store)
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(
            CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        )
        await waitForQuery(handle)

        let summaries = try #require(handle.value)
        #expect(summaries.map(\.entity.ref) == [james.entity.ref, bare.entity.ref])
        #expect(summaries[0].name == jamesName)
        #expect(summaries[1].name == nil && PersonTitleDisplay.title(summaries[1]) == bare.entity.ref)
        #expect(store.heldCatalogProjectDir == projectDir)
    }

    /// The fake composes nothing: with nothing seeded, a promoted Person's reads answer what Go
    /// answers for nothing, and a scripted failure is the one the test gives.
    @Test func personReadsComposeNothing() async throws {
        struct Scripted: Error {}
        let store = FakeStore()
        seedStore(store)
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person", key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
            CatalogSubjectType(
                id: "type-event", key: "event", origin: "provenencia", label: "Event",
                description: "", refPrefix: "EVT", candidateRefPrefix: "CEV"
            ),
        ]
        store.subjectsByGraph["g-1"] = [
            CatalogSubject(id: "sub-1", ref: "CPR-1", sourceID: "s1", subjectTypeID: "type-person", label: "", description: ""),
        ]
        var name = CatalogObservation(
            id: "o1", ref: "OBS-o1", citationID: "c1", subjectID: "sub-1", propertyID: "p-name",
            polarity: "positive", valueText: "James Robins", valueInteger: nil, valueDateID: "",
            valueNameID: "n-o1", nameForm: "James Robins", valueSubjectID: "", valueTermID: "",
            propertyKey: "name", propertyLabel: "Name", propertyValueType: "name"
        )
        name.nameParts = [part("James", "given"), part("Robins", "surname")]
        store.observationsByGraph["g-1"] = [name]
        let james = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")

        #expect(try await store.listConclusionSummaries(projectDir: projectDir, kind: .person, entityIDs: nil).isEmpty)
        do {
            _ = try await store.getConclusionDetail(projectDir: projectDir, entityID: james.entity.id)
            Issue.record("the detail answered with nothing seeded")
        } catch {
            #expect((error as? CoreInvokeError)?.engineCode == .conclusionNotFound)
        }
        let read = try await store.getProvenanceRecords(
            projectDir: projectDir,
            request: .fields([CatalogProvenancePair(ownerID: james.entity.id, propertyID: "p-name")])
        )
        #expect(read == CatalogProvenanceSheetRead())
        let memberships = try await store.listSubjectMemberships(projectDir: projectDir, graphID: "g-1")
        #expect(memberships.map(\.subjectID) == ["sub-1"] && memberships.allSatisfy { $0.summary == nil })
        let workspace = try await store.getPropertiesWorkspace(projectDir: projectDir)
        #expect(workspace.types.count == 2 && workspace.presentationsByKey.isEmpty)

        store.script.fail(CoreMethod.getPersonFamily, with: Scripted())
        do {
            _ = try await store.getPersonFamily(projectDir: projectDir, entityID: james.entity.id)
            Issue.record("a scripted failure did not throw")
        } catch {
            #expect(error is Scripted)
        }
    }

    @Test func conclusionDetailLoadsWhatTheStoreSeeds() async throws {
        let store = FakeStore()
        seedStore(store)
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person", key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        store.subjectsByGraph["g-1"] = [
            CatalogSubject(id: "sub-1", ref: "CPR-1", sourceID: "s1", subjectTypeID: "type-person", label: "", description: ""),
        ]
        let james = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")
        store.seededConclusionDetails[james.entity.id] = CatalogConclusionDetail(
            entity: james.entity, fields: [], memberCount: 1
        )

        let session = makeSession(store: store)
        let handle: QueryHandle<CatalogConclusionDetail> = session.query(
            CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: james.entity.id)
        )
        await waitForQuery(handle)

        let detail = try #require(handle.value)
        #expect(detail.entity == james.entity)
        #expect(detail.memberCount == 1)
        #expect(store.heldCatalogProjectDir == projectDir)
    }

    @Test func hiddenPolicies() {
        let registry = CatalogQueryRegistry.standard
        let project = ProjectKey(projectDir: projectDir)
        #expect(registry.hiddenPolicy(.conclusionDetail(project: project, entityId: "e1")) == .markStale)
        for key in conclusionListKeys(project) {
            #expect(registry.hiddenPolicy(key) == .markStale, "\(key)")
        }
        #expect(registry.hiddenPolicy(.sourcesList(project: project)) == .markStale)
        #expect(registry.hiddenPolicy(.sourceWorkspace(project: project, sourceId: "s1")) == .markStale)
    }

    @Test func ownIdNamesTheKeysOneRow() {
        let project = ProjectKey(projectDir: projectDir)
        #expect(CatalogQueryKey.conclusionDetail(project: project, entityId: "e1").ownId == "e1")
        #expect(CatalogQueryKey.personClaims(project: project, entityId: "e1").ownId == "e1")
        #expect(CatalogQueryKey.personFamily(project: project, entityId: "e1").ownId == "e1")
        #expect(CatalogQueryKey.personEvents(project: project, entityId: "e1").ownId == "e1")
        #expect(CatalogQueryKey.personRecordLinks(project: project, entityId: "e1").ownId == "e1")
        #expect(CatalogQueryKey.evidenceGraph(project: project, graphId: "g1").ownId == "g1")
        #expect(CatalogQueryKey.evidenceGraphPositions(project: project, graphId: "g1").ownId == "g1")
        #expect(CatalogQueryKey.citationCounts(project: project, graphId: "g1").ownId == "g1")
        #expect(CatalogQueryKey.propertyTerms(project: project, propertyId: "p1").ownId == "p1")
        #expect(CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1").ownId == "s1")
        #expect(CatalogQueryKey.typeSuggestions(project: project, typeId: "t1").ownId == "t1")
        #expect(CatalogQueryKey.conclusionList(project: project, kind: .person).ownId == nil)
        #expect(CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "a1").ownId == nil)

        for key in [
            CatalogQueryKey.conclusionDetail(project: project, entityId: "e1"),
            .personClaims(project: project, entityId: "e1"),
            .personFamily(project: project, entityId: "e1"),
            .personEvents(project: project, entityId: "e1"),
            .personRecordLinks(project: project, entityId: "e1"),
        ] {
            #expect(key.kind.descriptor.deletedWith == .handle)
        }
        for kind in [CatalogQueryKey.Kind.fixed(.evidenceGraph), .fixed(.evidenceGraphPositions), .fixed(.citationCounts)] {
            #expect(kind.descriptor.deletedWith == .evidenceGraph)
            #expect(kind.descriptor.countsTowardHiddenCap)
        }
        #expect(CatalogQueryKey.Kind.fixed(.sourceWorkspace).descriptor.deletedWith == .source)
        #expect(CatalogQueryKey.Kind.fixed(.typeSuggestions).descriptor.deletedWith == .sourceType)
        #expect(CatalogQueryKey.Kind.fixed(.sourceWorkspace).descriptor.countsTowardHiddenCap)
        #expect(CatalogQueryKey.Kind.fixed(.typeSuggestions).descriptor.countsTowardHiddenCap)
        let citationsKey = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "a1")
        #expect(citationsKey.kind.descriptor.deletedWith == .evidenceGraph)
        #expect(citationsKey.kind.descriptor.entityId(citationsKey) == "g1")
        let termsKey = CatalogQueryKey.propertyTerms(project: project, propertyId: "p1")
        #expect(termsKey.kind.descriptor.deletedWith == nil)
        #expect(termsKey.kind.descriptor.entityId(termsKey) == "p1")
        #expect(CatalogQueryKey.Kind.fixed(.sourcesList).descriptor.invalidateOn.isEmpty)
        #expect(CatalogQueryKey.Kind.fixed(.sourceTypesList).descriptor.invalidateOn.isEmpty)
        let deleted = CatalogQueryFollows.deleted(.source)
        let effects = CatalogWriteEffects(deleted: [
            CatalogWriteEffectsDeleted(entity: .source, ids: ["s1"]),
            CatalogWriteEffectsDeleted(entity: .sourceType, ids: ["t1"]),
        ])
        #expect(!deleted.isCatalogWide)
        #expect(deleted.ids(in: effects) == ["s1"])
        #expect(CatalogQueryFollows.deleted(.handle).ids(in: effects).isEmpty)
    }

    /// T-4 (AC-3.1): a key is a value: kind, project and the factory's ids.
    @Test func keysAreValues() {
        let project = ProjectKey(projectDir: projectDir)
        let key = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "a1")
        #expect(key.kind == .fixed(.citationsByArtifact))
        #expect(key.project == project)
        #expect(key.ids == ["g1", "a1"])
        #expect(key.ownId == nil)
        #expect(key.citationGraphId == "g1" && key.citationArtifactId == "a1")
        let same = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "a1")
        #expect(key == same)
        #expect(key.hashValue == same.hashValue)
        #expect(key != CatalogQueryKey.citationsByArtifact(project: project, graphId: "g1", artifactId: "a2"))
        #expect(CatalogQueryKey.conclusionDetail(project: project, entityId: "e1").id == "e1")
        #expect(CatalogQueryKey.conclusionList(project: project, kind: .person).ids.isEmpty)
    }

    /// A primary kind's list key names the kind, and the kind list holds every kind's list once.
    @Test func conclusionListKeysNameTheirKind() {
        let project = ProjectKey(projectDir: projectDir)
        for kind in EvidencePrimaryKind.allCases {
            let key = CatalogQueryKey.conclusionList(project: project, kind: kind)
            #expect(key.kind == .conclusionList(kind), "\(kind)")
            #expect(key.ids.isEmpty, "\(kind)")
            #expect(CatalogQueryKey.Kind.allCases.contains(key.kind), "\(kind)")
            #expect(key.kind.descriptor.kind == key.kind, "\(kind)")
        }
        #expect(
            CatalogQueryKey.Kind.allCases.count
                == CatalogQueryKey.Kind.Fixed.allCases.count + EvidencePrimaryKind.allCases.count
        )
    }

    @Test func everyKindHasOneDescriptor() {
        let kinds = CatalogQueryKey.Kind.allCases
        let described = kinds.map { kind -> CatalogQueryKey.Kind in
            let descriptor = kind.descriptor
            #expect(descriptor.kind == kind)
            return descriptor.kind
        }
        #expect(Set(described) == Set(kinds))

        // Omitting one kind from the observed set fails the same equality and names it.
        let planted = Set(described.filter { $0 != .fixed(.sourcesList) })
        let missing = Set(kinds).subtracting(planted)
        #expect(missing == [.fixed(.sourcesList)])
        #expect(planted != Set(kinds))
    }

    @Test func lastUpdatedPatchesAreDeclaredOnTheConclusionListsAndSources() {
        let project = ProjectKey(projectDir: projectDir)
        func follows(_ key: CatalogQueryKey) -> CatalogQueryFollows? {
            key.kind.descriptor.patches.compactMap(\.follows).first
        }
        for key in conclusionListKeys(project) {
            #expect(follows(key) == .handle, "\(key)")
        }
        let sourcesList = CatalogQueryKey.sourcesList(project: project)
        let sourcePatches = sourcesList.kind.descriptor.patches
        #expect(sourcePatches.count == 3)
        #expect(sourcePatches[0].follows == .source)
        #expect(sourcePatches[1].follows == nil)
        #expect(sourcePatches[2].follows == .deleted(.source))
        let typeFollows = CatalogQueryKey.sourceTypesList(project: project).kind.descriptor.patches.compactMap(\.follows)
        #expect(!typeFollows.contains(.handle) && !typeFollows.contains(.source))
    }

    @Test func eventAndPlaceListsAreGosRowsAsGiven() async throws {
        let store = FakeStore()
        let late = CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: "e2", ref: "EVT-2", subjectTypeID: "t", label: ""),
            title: CatalogEventTitle(rule: .ref, ref: "EVT-2")
        )
        let early = CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "EVT-1", subjectTypeID: "t", label: ""),
            title: CatalogEventTitle(rule: .ref, ref: "EVT-1")
        )
        store.seededConclusionSummaries[.event] = [late, early].map { .event($0) }
        let place = CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "p1", ref: "PLC-1", subjectTypeID: "t", label: ""),
            names: ["Montréal", "Montreal"]
        )
        store.seededConclusionSummaries[.place] = [.place(place)]
        let detail = CatalogConclusionDetail(entity: early.entity, fields: [], memberCount: 1, summary: .event(early))
        store.seededConclusionDetails = [early.entity.id: detail]
        let session = makeSession(store: store)

        let events: QueryHandle<CatalogListRows<CatalogEventSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .event))
        let places: QueryHandle<CatalogListRows<CatalogPlaceSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .place))
        let page: QueryHandle<CatalogConclusionDetail> = session.query(
            .conclusionDetail(project: session.projectKey, entityId: early.entity.id)
        )
        await waitForQuery(events)
        await waitForQuery(places)
        await waitForQuery(page)
        // Order is Go's; the fake does not re-sort or re-derive.
        #expect(events.value == [late, early])
        #expect(places.value == [place])
        #expect(page.value?.summary?.event == early)
    }

    private func part(_ value: String, _ type: String) -> CatalogNameValuePart {
        CatalogNameValuePart(value: value, type: type)
    }

    @Test func registryBackedQueryDoesNotRecallLoader() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)

        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)

        store.sourcesByProject[projectDir] = [
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "", title: "Beta", description: ""),
        ]

        let _: QueryHandle<[CatalogSource]> = session.query(key)
        await Task.yield()
        #expect(handle.value?.first?.title == "Alpha")
    }

    @Test func setQueryValueSkipsLoader() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let seeded = [
            CatalogSource(id: "seed", ref: "SRC-SEED", sourceTypeID: "", title: "Seeded", description: ""),
        ]

        session.setQueryValue(key, value: seeded)
        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await Task.yield()
        #expect(handle.status == .ready)
        #expect(handle.value == seeded)
        #expect(store.heldCatalogProjectDir == nil)
    }

    @Test func applyUpdatedSourceLeavesOtherCachedWorkspacesUntouched() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        let session = makeSession(store: store)
        let project = session.projectKey
        let firstKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let secondKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s2")

        let firstHandle: QueryHandle<CatalogSourceWorkspace> = session.query(firstKey)
        let secondHandle: QueryHandle<CatalogSourceWorkspace> = session.query(secondKey)
        await waitForQuery(firstHandle)
        await waitForQuery(secondHandle)
        #expect(firstHandle.value?.source.title == "Alpha")
        #expect(secondHandle.value?.source.title == "Beta")

        let updated = CatalogSource(
            id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Renamed", description: "New desc"
        )
        session.apply(.updatedSource(updated))

        #expect(firstHandle.value?.source.title == "Renamed")
        #expect(secondHandle.value?.source.title == "Beta")
    }

    @Test func applyUpdatedSourcePatchesListAndWorkspace() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let listKey = CatalogQueryKey.sourcesList(project: project)
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")

        let listHandle: QueryHandle<[CatalogSource]> = session.query(listKey)
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        await waitForQuery(listHandle)
        await waitForQuery(workspaceHandle)
        store.heldCatalogProjectDir = nil

        let updated = CatalogSource(
            id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Renamed", description: "New desc"
        )
        session.apply(.updatedSource(updated))

        #expect(listHandle.value?.first?.title == "Renamed")
        #expect(workspaceHandle.value?.source.title == "Renamed")
        #expect(store.heldCatalogProjectDir == nil)
    }

    /// An equal row patch changes nothing: the Sources list's revision stays put.
    @Test func anEqualSourceRowPatchLeavesTheListRevisionUnchanged() async throws {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let listKey = CatalogQueryKey.sourcesList(project: session.projectKey)
        let listHandle: QueryHandle<[CatalogSource]> = session.query(listKey)
        await waitForQuery(listHandle)
        let held = try #require(listHandle.value?.first)
        let before = session.inputRevision(listKey)

        session.apply(.updatedSource(held))

        #expect(session.inputRevision(listKey) == before)
    }

    /// A Source page write puts each row it carries on the cached page, in order, and reloads
    /// nothing; another Source's page and a write the page already holds change nothing.
    @Test func sourcePageWritePatchesTheWorkspace() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        store.artifactsBySource["s1"] = [catalogArtifact("a1"), catalogArtifact("a2")]
        store.metadataByOwner[MetadataOwner(level: .artifact, id: "a1")] = [catalogMetadataEntry(author, "old")]
        let session = makeSession(store: store)
        let project = session.projectKey
        let first: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
        let second: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s2"))
        await waitForQuery(first)
        await waitForQuery(second)
        let calls = store.getSourceWorkspaceCalls
        let secondBefore = second.value
        let x = [catalogMetadataEntry(author, "new")]
        let note = CatalogSourceNote(id: "n1", sourceID: "s1", body: "First look", authorDisplayName: "A", createdAt: "")
        let assessment = CatalogCredibilityAssessment(
            id: "c1", sourceID: "s1", gradeID: "g", gradeKey: "reliable", gradeLabel: "Reliable", argument: "Signed."
        )

        /// Applies the write and expects the page's revision to move by `moves`.
        func write(_ writes: [CatalogSourcePageWrite], moves: Int) async {
            let before = first.revision
            session.apply(.empty, .wroteSourcePage(sourceId: "s1", writes: writes))
            await session.settleWrites()
            #expect(first.revision - before == moves)
        }

        await write([.metadataRows(owner: MetadataOwner(level: .artifact, id: "a1"), entries: x)], moves: 1)
        #expect(first.value?.artifactMetadata["a1"] == x)
        #expect(first.value?.metadata.isEmpty == true)
        #expect(first.value?.artifactMetadata["a2"] == [])
        await write([.metadataRows(owner: MetadataOwner(level: .source, id: "s1"), entries: x)], moves: 1)
        #expect(first.value?.metadata == x)

        // A note is appended, then replaced by id; an equal note changes nothing.
        await write([.note(note)], moves: 1)
        #expect(first.value?.notes == [note])
        var edited = note
        edited.body = "Second look"
        await write([.note(edited)], moves: 1)
        #expect(first.value?.notes == [edited])
        await write([.note(edited)], moves: 0)

        await write([.credibility(assessment)], moves: 1)
        #expect(first.value?.credibility == assessment)
        await write([.credibility(assessment)], moves: 0)

        // A new Artifact lands with its rows in one list.
        let a3 = catalogArtifact("a3", label: "Back page")
        await write([
            .artifact(a3), .metadataRows(owner: MetadataOwner(level: .artifact, id: "a3"), entries: x),
        ], moves: 1)
        #expect(first.value?.artifacts.map(\.id) == ["a1", "a2", "a3"])
        #expect(first.value?.artifactMetadata["a3"] == x)
        var renamed = a3
        renamed.label = "Front page"
        await write([.artifact(renamed)], moves: 1)
        #expect(first.value?.artifacts.last?.label == "Front page")

        // Owners the page cannot place change nothing.
        for owner in [MetadataOwner(level: .artifact, id: "a9"), MetadataOwner(level: .citation, id: "c1")] {
            await write([.metadataRows(owner: owner, entries: x)], moves: 0)
        }
        // A graph it holds no entry for reads as empty, so empty rows are equal; other rows are stored.
        let graph = MetadataOwner(level: .graph, id: "g1")
        await write([.metadataRows(owner: graph, entries: [])], moves: 0)
        await write([.metadataRows(owner: graph, entries: x)], moves: 1)
        #expect(first.value?.graphMetadata["g1"] == x)

        #expect(second.value == secondBefore)
        #expect(store.getSourceWorkspaceCalls == calls)
        #expect(CatalogQueryRegistry.standard.invalidations(
            by: .wroteSourcePage(sourceId: "s1", writes: [])
        ).isEmpty)
    }

    /// A page left for another place keeps its saved rows current: written in place, not stale.
    @Test func sourcePageWriteKeepsAHiddenPageCurrent() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: .sourcePage(sourceId: "s1"))
        await session.settleWrites()
        session.apply(location: .sectionRoot(.persons))
        await session.settleWrites()
        let page: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(
            .sourceWorkspace(project: session.projectKey, sourceId: "s1")
        )
        let calls = store.getSourceWorkspaceCalls
        let note = CatalogSourceNote(id: "n1", sourceID: "s1", body: "Kept", authorDisplayName: "A", createdAt: "")

        session.apply(.empty, .wroteSourcePage(sourceId: "s1", writes: [.note(note)]))
        await session.settleWrites()
        #expect(page?.value?.notes == [note])
        #expect(page?.isStale == false)
        #expect(store.getSourceWorkspaceCalls == calls)
    }

    /// T-12 (AC-2.2): a created Source reports `source_holdings` for itself, and its row arrives by
    /// that one by-id read, with no mutation and no whole-list read.
    @Test func aCreatedSourceArrivesByItsReRead() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)

        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)

        let callsBefore = store.listSourcesCalls
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "", title: "New Row", description: "")
        )

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s2"])]))
        await session.settleWrites()
        // The returned row is appended (the Sources list sorts for display).
        #expect(handle.value?.map(\.title) == ["Alpha", "New Row"])
        #expect(store.listSourcesByIDCalls == [["s2"]])
        #expect(store.listSourcesCalls == callsBefore)
    }

    /// T-14: a write's effects name the Evidence graphs to reload, one warmed key each
    /// (`revalidatedKeys`); no mutation names a graph, a Source delete included.
    @Test func evidenceGraphEffectsReloadOnlyThatGraph() {
        let session = makeSession()
        let project = session.projectKey
        let graph1Key = CatalogQueryKey.evidenceGraph(project: project, graphId: "g-1")
        let graph2Key = CatalogQueryKey.evidenceGraph(project: project, graphId: "g-2")
        session.setQueryValue(graph1Key, value: EvidenceGraphRows(graphId: "g-1"))
        session.setQueryValue(graph2Key, value: EvidenceGraphRows(graphId: "g-2"))
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g-2"])) == [graph2Key])
        #expect(CatalogQueryKey.Kind.fixed(.evidenceGraph).descriptor.invalidateOn.isEmpty)
    }

    /// AC-1.6 to AC-1.8: a patched graph reloads neither its rows nor its cells key; one the write
    /// reloads whole reloads both; a page built from the graph's records follows either way.
    @Test func patchedGraphKeepsItsRowsAndCells() {
        let session = makeSession()
        let project = session.projectKey
        let rowsKey = CatalogQueryKey.evidenceGraph(project: project, graphId: "g-1")
        let cellsKey = CatalogQueryKey.evidenceGraphPositions(project: project, graphId: "g-1")
        let pageKey = CatalogQueryKey.personRecordLinks(project: project, entityId: "e1")
        session.setQueryValue(rowsKey, value: EvidenceGraphRows(graphId: "g-1"))
        session.setQueryValue(cellsKey, value: [String: CatalogGridCell]())
        session.setQueryValue(pageKey, value: CatalogPersonRecordLinks(
            graphs: [], inputs: CatalogPageInputs(evidenceGraphs: ["g-1"])
        ))
        let patched = session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"]))
        #expect(patched == [pageKey])
        let whole = session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g-1"], patchedEvidenceGraphs: []))
        #expect(Set(whole) == [rowsKey, cellsKey, pageKey])
    }

    /// The graphs a write patches are not reloaded; the slots read the write's ids.
    @Test func reloadedGraphsLeaveOutPatchedOnes() {
        let effects = CatalogWriteEffects(
            handles: ["e1"], evidenceGraphs: ["g1", "g2"], patchedEvidenceGraphs: ["g1"]
        )
        #expect(effects.reloadedEvidenceGraphs == ["g2"])
        #expect(CatalogQueryFollows.reloadedEvidenceGraphs.ids(in: effects) == ["g2"])
        #expect(CatalogQueryFollows.patchedEvidenceGraphs.ids(in: effects) == ["g1"])
        #expect(CatalogQueryFollows.anyOf([.patchedEvidenceGraphs, .touchedHandles]).ids(in: effects) == ["g1", "e1"])
    }

    // MARK: An Observation write patches its graph

    private func graphObservation(
        _ id: String, subject: String = "s1", label: String = "Occupation", text: String
    ) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: "OBS-\(id)", citationID: "c1", subjectID: subject, propertyID: "p-\(label)",
            polarity: "positive", valueText: text, valueInteger: nil, valueDateID: "", valueNameID: "",
            valueSubjectID: "", valueTermID: "", propertyKey: label.lowercased(), propertyLabel: label,
            propertyValueType: "text"
        )
    }

    private func graphMembership(label: String) -> CatalogSubjectMembership {
        CatalogSubjectMembership(
            subjectID: "s1", claimID: "c1",
            entity: CatalogCanonicalEntity(id: "e-member", ref: "PER-1", subjectTypeID: "t", label: label),
            kind: "person"
        )
    }

    /// A store with graph `g-1` of two placed Subjects, `s1` promoted to `e-member`, and one text
    /// row on each; the graph is on screen and loaded.
    private func shownGraph() async -> (WorkspaceSession, FakeStore, QueryHandle<EvidenceGraphRows>) {
        let store = FakeStore()
        store.subjectsByGraph["g-1"] = ["s1", "s2"].map {
            CatalogSubject(id: $0, ref: "CPR-\($0)", sourceID: "src-1", subjectTypeID: "type-person", label: $0, description: "")
        }
        for (index, id) in ["s1", "s2"].enumerated() {
            store.subjectPositionsBySubject[id] = CatalogSubjectPosition(subjectID: id, gridX: 0, gridY: Int64(index * 2))
        }
        store.observationsByGraph["g-1"] = [
            graphObservation("o1", text: "Farmer"), graphObservation("o2", subject: "s2", text: "Cook"),
        ]
        store.membershipBySubject["s1"] = graphMembership(label: "Ada")
        let session = makeSession(store: store)
        session.apply(location: .evidenceGraph(sourceId: "src-1", graphId: "g-1", title: nil))
        await session.settleWrites()
        let handle: QueryHandle<EvidenceGraphRows> = session.query(.evidenceGraph(project: session.projectKey, graphId: "g-1"))
        return (session, store, handle)
    }

    private let patchedG1 = CatalogWriteEffects(evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"])
    private let patchedG1DeletingO2 = CatalogWriteEffects(
        evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"],
        deleted: [CatalogWriteEffectsDeleted(entity: .observation, ids: ["o2"])]
    )

    /// D-4: a graph the write patched but the mutation does not carry reloads whole.
    @Test func patchedGraphWithoutItsWritesReloads() async {
        let (session, store, handle) = await shownGraph()
        var loads = store.listSubjectsGraphIDs.count

        session.apply(patchedG1)
        await session.settleWrites()
        #expect(store.listSubjectsGraphIDs.count == loads + 1)

        loads = store.listSubjectsGraphIDs.count
        session.apply(patchedG1, .wroteEvidenceGraph(graphId: "g-2", writes: []))
        await session.settleWrites()
        #expect(store.listSubjectsGraphIDs.count == loads + 1)
        #expect(handle.value != nil)
    }

    /// AC-1.1 to AC-1.3: the rows are patched in place, the card follows, and nothing is read whole.
    @Test func observationWritePatchesItsGraph() async throws {
        let (session, store, handle) = await shownGraph()
        let loads = store.listSubjectsGraphIDs.count
        let miller = graphObservation("o1", text: "Miller")

        session.apply(patchedG1DeletingO2, .wroteEvidenceGraph(graphId: "g-1", writes: [
            .observation(miller), .observation(graphObservation("o3", label: "Age", text: "34")),
        ]))
        await session.settleWrites()

        let rows = try #require(handle.value)
        #expect(rows.observations.map(\.id) == ["o1", "o3"])
        #expect(rows.observations.first?.valueText == "Miller")
        let person = CatalogSubjectType(
            id: "type-person", key: "person", origin: "provenencia", label: "Person", description: "",
            refPrefix: "PER", candidateRefPrefix: "CPR"
        )
        let snapshot = EvidenceGraphSnapshot.build(rows: rows, types: [person], rules: [])
        #expect(snapshot.primary(id: "s1")?.observations.map(\.propertyLabel) == ["Age", "Occupation"])
        #expect(snapshot.primary(id: "s2")?.isCited == false)
        #expect(store.listSubjectsGraphIDs.count == loads)
        #expect(!handle.isStale)
    }

    /// D-5, D-6: the memberships and Event titles are re-read for a write that touches a member
    /// handle, and once for a patched graph; a handle the graph does not hold re-reads nothing.
    @Test func evidenceGraphRereadsTitlesForItsMemberHandles() async throws {
        let (session, store, handle) = await shownGraph()
        let loads = store.listSubjectsGraphIDs.count
        func reads() -> Int { store.script.calls(CoreMethod.listSubjectMemberships).count }
        var before = reads()

        store.membershipBySubject["s1"] = graphMembership(label: "Ada King")
        session.apply(CatalogWriteEffects(handles: ["e-member"]))
        await session.settleWrites()
        #expect(reads() == before + 1)
        #expect(handle.value?.memberships.first?.entity.label == "Ada King")

        before = reads()
        session.apply(CatalogWriteEffects(handles: ["e-other"]))
        await session.settleWrites()
        #expect(reads() == before)

        before = reads()
        session.apply(
            CatalogWriteEffects(handles: ["e-member"], evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"]),
            .wroteEvidenceGraph(graphId: "g-1", writes: [])
        )
        await session.settleWrites()
        #expect(reads() == before + 1)
        #expect(store.listSubjectsGraphIDs.count == loads)
    }

    /// A graph that is not on screen reaches its member handle's write through its hidden
    /// policy (stale, no read), and still re-reads its titles for a write that patched it.
    @Test func hiddenEvidenceGraphGoesStaleForItsMemberHandles() async throws {
        let (session, store, handle) = await shownGraph()
        session.apply(location: .sectionRoot(.persons))
        await session.settleWrites()
        let loads = store.listSubjectsGraphIDs.count
        func reads() -> Int { store.script.calls(CoreMethod.listSubjectMemberships).count }
        var before = reads()

        session.apply(CatalogWriteEffects(handles: ["e-member"]))
        await session.settleWrites()
        #expect(reads() == before)
        #expect(handle.isStale)

        let (patched, patchedStore, patchedHandle) = await shownGraph()
        patched.apply(location: .sectionRoot(.persons))
        await patched.settleWrites()
        before = patchedStore.script.calls(CoreMethod.listSubjectMemberships).count
        patched.apply(
            CatalogWriteEffects(handles: ["e-member"], evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"]),
            .wroteEvidenceGraph(graphId: "g-1", writes: [])
        )
        await patched.settleWrites()
        #expect(patchedStore.script.calls(CoreMethod.listSubjectMemberships).count == before + 1)
        #expect(!patchedHandle.isStale)
        #expect(patchedStore.listSubjectsGraphIDs.count == loads)
    }

    /// D-4: a graph write is patch-only and invalidates nothing.
    @Test func graphWritesAreNoInvalidation() {
        let mutation = CatalogMutation.wroteEvidenceGraph(graphId: "g-1", writes: [])
        #expect(mutation.invalidationKind == nil)
        #expect(CatalogQueryRegistry.standard.invalidations(by: mutation).isEmpty)
    }

    /// Work under a Source moves its "Updated" revision. The write reports its
    /// activity, so the cached row is patched in place: no reload, no stale mark.
    @Test func applySourceWriteEffectsPatchesTheListRowWithoutReloading() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)

        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)
        store.heldCatalogProjectDir = nil

        let activity = CatalogActivity(revision: 42, at: "2026-10-15T16:00:00Z")
        session.apply(CatalogWriteEffects(sourceScopes: ["s1"], activity: activity))
        await Task.yield()
        #expect(handle.value?.first?.updated == activity)
        #expect(!handle.isFetching)
        #expect(store.heldCatalogProjectDir == nil)

        // Not stale either: the next `query` is served from the patched value.
        let _: QueryHandle<[CatalogSource]> = session.query(key)
        #expect(!handle.isFetching)
        #expect(handle.value?.first?.updated == activity)
    }

    /// Writes under a Source report their activity in `WriteEffects`, so no
    /// mutation reloads the Sources list; the row is patched instead.
    @Test func sourceWritesDoNotInvalidateTheSourcesList() {
        let registry = CatalogQueryRegistry.standard
        let list = CatalogQueryKey.Kind.fixed(.sourcesList)
        let writes: [CatalogMutation] = [
            .wroteSourcePage(sourceId: "s1", writes: []),
        ]
        for mutation in writes {
            #expect(!registry.invalidations(by: mutation).contains(list), "\(mutation)")
        }
    }

    /// T-17 (AC-2.14): Source-page and graph writes no longer ride the blanket
    /// Conclusion triggers; their effects name the handles they moved.
    @Test func blanketTriggersAreGone() {
        let registry = CatalogQueryRegistry.standard
        let conclusionKeys: [CatalogQueryKey.Kind] = [
            .conclusionList(.person), .conclusionList(.event), .conclusionList(.place), .fixed(.conclusionDetail),
        ]
        for mutation: CatalogMutation in [
            .wroteSourcePage(sourceId: "s1", writes: []),
        ] {
            let invalidations = registry.invalidations(by: mutation)
            for key in conclusionKeys {
                #expect(!invalidations.contains(key), "\(mutation) \(key)")
            }
        }
    }

    /// T-13 (AC-4.7): a field write reports `source_vocabulary`, which the Metadata fields list does
    /// not follow: its rows arrive by the mutation and `deleted`, so no `listMetadataFields` call
    /// follows, on screen or off. The types list still reloads.
    @Test func applyFieldCRUDInvalidatesMetadataList() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let fieldsKey = CatalogQueryKey.metadataFieldsList(project: project)
        let typesKey = CatalogQueryKey.sourceTypesList(project: project)

        session.apply(location: WorkspaceLocation(section: .metadata))
        #expect(session.visibleKeys.contains(fieldsKey))
        let fieldsHandle: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)
        let typesHandle: QueryHandle<[CatalogSourceType]> = session.query(typesKey)
        await waitForQuery(fieldsHandle)
        await waitForQuery(typesHandle)
        func fieldReads() -> Int { store.script.calls(CoreMethod.listMetadataFields).count }
        let reads = fieldReads()

        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t9", key: "map", origin: "user", label: "Map", description: ""),
        ]

        // A field write reports `source_vocabulary`; the field relabel also names the Source pages
        // through its mutation and patches its row, and a delete also reports the field's id.
        let effects = CatalogWriteEffects(lists: [.sourceVocabulary])
        let updated: CatalogMutation = .updatedMetadataField(catalogMetadataField("f1", label: "Writer"))
        session.apply(effects)
        await session.settleWrites()
        #expect(fieldsHandle.value?.first?.label == "Author")
        session.apply(effects, updated)
        await session.settleWrites()
        #expect(fieldsHandle.value?.first?.label == "Writer")
        session.apply(CatalogWriteEffects(
            lists: [.sourceVocabulary],
            deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: ["f1"])]
        ))
        await session.settleWrites()
        #expect(fieldsHandle.value?.isEmpty == true)
        #expect(fieldReads() == reads)
        #expect(typesHandle.value?.first?.label == "Map")
    }

    @Test func applyTypeCRUDInvalidatesTypesList() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let typesKey = CatalogQueryKey.sourceTypesList(project: project)
        let fieldsKey = CatalogQueryKey.metadataFieldsList(project: project)

        let typesHandle: QueryHandle<[CatalogSourceType]> = session.query(typesKey)
        let fieldsHandle: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)
        await waitForQuery(typesHandle)
        await waitForQuery(fieldsHandle)

        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t2", key: "photo", origin: "user", label: "Photo", description: ""),
        ]
        store.fieldsByProject[projectDir] = [
            CatalogMetadataField(
                id: "f9", key: "place", origin: "user", label: "Place", dataType: "text", description: ""
            ),
        ]

        // A type write reports `source_vocabulary`, which the types list follows; the fields list
        // does not (its rows arrive by mutation), and no Source page follows it.
        session.apply(CatalogWriteEffects(lists: [.sourceVocabulary]))
        let _: QueryHandle<[CatalogSourceType]> = session.query(typesKey)
        await waitForQuery(typesHandle)
        #expect(typesHandle.value?.first?.label == "Photo")
        let _: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)
        await waitForQuery(fieldsHandle)
        #expect(fieldsHandle.value?.first?.label == "Author")
    }

    /// STEP-3 (D-7): a suggestion write patches its type's suggestions and the list's count, and
    /// invalidates only the Source pages; no other key reloads.
    @Test func wroteTypeSuggestionsInvalidatesOnlySourcePages() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let suggestionsKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        let otherSuggestionsKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t2")
        let typesKey = CatalogQueryKey.sourceTypesList(project: project)

        store.suggestionsByType["t2"] = []

        let suggestionsHandle: QueryHandle<[CatalogTypeSuggestion]> = session.query(suggestionsKey)
        let otherHandle: QueryHandle<[CatalogTypeSuggestion]> = session.query(otherSuggestionsKey)
        let typesHandle: QueryHandle<[CatalogSourceType]> = session.query(typesKey)
        await waitForQuery(suggestionsHandle)
        await waitForQuery(otherHandle)
        await waitForQuery(typesHandle)
        let loads = store.listTypeSuggestionsTypeIDs.count

        let date = CatalogMetadataField(
            id: "f2", key: "date", origin: "user", label: "Date", dataType: "date", description: ""
        )
        let edit = CatalogTypeSuggestionEdit(
            suggestions: [CatalogTypeSuggestion(field: date, sortOrder: 0)], suggestedFieldCount: 1
        )
        session.apply(.wroteTypeSuggestions(typeId: "t1", edit: edit))
        await session.settleWrites()

        #expect(suggestionsHandle.value == edit.suggestions)
        #expect(otherHandle.value?.isEmpty == true)
        #expect(typesHandle.value?.first?.label == "Book")
        #expect(store.listTypeSuggestionsTypeIDs.count == loads)
        #expect(!suggestionsHandle.isStale && !otherHandle.isStale && !typesHandle.isStale)
    }

    /// STEP-5 (D-19): a Save that carried citation formats marks every cached Source page stale
    /// and leaves the types list alone; a Details-only Save applies no such mutation.
    @Test func changedCitationFormatsInvalidatesSourcePages() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        let session = makeSession(store: store)
        let project = session.projectKey
        let first: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
        let second: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s2"))
        let types: QueryHandle<[CatalogSourceType]> = session.query(.sourceTypesList(project: project))
        await waitForQuery(first)
        await waitForQuery(second)
        await waitForQuery(types)

        #expect(session.registry.invalidations(by: .changedCitationFormats(typeId: "t1")) == [
            .fixed(.sourceWorkspace), .fixed(.citationsByArtifact),
        ])
        session.apply(.changedCitationFormats(typeId: "t1"))
        await session.settleWrites()

        #expect(first.isStale && second.isStale)
        #expect(!types.isStale)
    }

    @Test func sessionUsesStandardRegistryByDefault() {
        let session = makeSession()
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        #expect(session.registry.hiddenPolicy(key) == .markStale)
    }

    @Test func invalidationsComeFromRegistrySpecs() {
        let registry = CatalogQueryRegistry.standard
        let project = ProjectKey(projectDir: projectDir)
        let source = CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t2", title: "T", description: "")

        #expect(registry.invalidations(by: .updatedSource(source)).isEmpty)

        // A vocabulary write names its lists through its effects, not a mutation. A field
        // relabel reaches the pages that show it through the write's `field_boards`, so its
        // mutation is patch-only, as a field create is.
        let relabelled = catalogMetadataField("f1", label: "Author")
        #expect(registry.invalidations(by: .createdMetadataField(relabelled)).isEmpty)
        #expect(registry.invalidations(by: .updatedMetadataField(relabelled)).isEmpty)
        #expect(registry.invalidations(
            by: .wroteTypeSuggestions(typeId: "t1", edit: CatalogTypeSuggestionEdit(suggestions: [], suggestedFieldCount: 0))
        ) == [.fixed(.sourceWorkspace), .fixed(.citationsByArtifact)])
        // A mutation names no graph key: the graph is reached through each kind's
        // `refreshes` (pinned by `observationWriteLeavesPropertiesWorkspaceSettled`).
        let formats = registry.invalidations(by: .changedCitationFormats(typeId: "t1"))
        #expect(!formats.contains(.fixed(.evidenceGraph)))
        // Keyed reads invalidate nothing: each kind's `refresh` follows them.
        #expect(CatalogQueryKey.Kind.fixed(.citationCounts).descriptor.refreshes.map(\.follows) == [.reads(.citations)])
        #expect(
            CatalogQueryKey.Kind.fixed(.citationsByArtifact).descriptor.refreshes.map(\.follows)
                == [.reads(.citations), .reads(.citationBoards), .anyOf([.deleted(.metadataField), .reads(.fieldBoards)])]
        )
        #expect(
            CatalogQueryKey.Kind.fixed(.evidenceGraphProgress).descriptor.refreshes.map(\.follows)
                == [.reads(.evidenceGraphProgress)]
        )
        #expect(
            CatalogQueryKey.Kind.fixed(.evidenceGraphsList).descriptor.refreshes.map(\.follows)
                == [.reads(.evidenceGraphs)]
        )
        // The effect slots a key follows are declared on its kind.
        #expect(
            CatalogQueryKey.Kind.fixed(.evidenceGraph).descriptor.refreshes.map(\.follows)
                == [.reloadedEvidenceGraphs, .anyOf([.patchedEvidenceGraphs, .touchedHandles])]
        )
        for kind in Self.conclusionListKinds {
            #expect(
                kind.descriptor.refreshes.map(\.follows)
                    == [.excluding(.touchedHandles, .deleted(.handle)), .list(.propertyVocabulary)],
                "\(kind)"
            )
            guard case .run = kind.descriptor.refreshes[0].action else {
                Issue.record("\(kind)'s first refresh is not a partial re-read")
                continue
            }
        }
        // T-5 (AC-3.3): the five per-entity kinds follow their inputs and their own handle.
        for kind in [
            CatalogQueryKey.Kind.fixed(.conclusionDetail), .fixed(.personClaims), .fixed(.personFamily), .fixed(.personEvents), .fixed(.personRecordLinks),
        ] {
            let descriptor = kind.descriptor
            #expect(
                descriptor.refreshes.map(\.follows)
                    == [.touchedHandles, .evidenceGraphs, .reads(.sourceRecords), .touchedHandles, .list(.propertyVocabulary)],
                "\(kind)"
            )
            #expect(descriptor.whenHidden == .markStale, "\(kind)")
            #expect(descriptor.deletedWith == .handle, "\(kind)")
        }
        // A read follows only its own entry of the effects.
        let reads = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .citations, ids: ["g-1"])])
        #expect(CatalogQueryFollows.reads(.citations).ids(in: reads) == ["g-1"])
        #expect(CatalogQueryFollows.reads(.evidenceGraphProgress).ids(in: reads).isEmpty)
        #expect(registry.hiddenPolicy(.citationCounts(project: project, graphId: "g1")) == .markStale)
        // Grades are seeded vocabulary with no CRUD surface, so nothing stales them.
        let everyMutation: [CatalogMutation] = [
            .updatedSource(source),
            .createdMetadataField(catalogMetadataField("f2", label: "Date")),
            .updatedMetadataField(catalogMetadataField("f1", label: "Author")),
            .wroteTypeSuggestions(typeId: "t1", edit: CatalogTypeSuggestionEdit(suggestions: [], suggestedFieldCount: 0)),
            .wroteSourcePage(sourceId: "s1", writes: []),
        ]
        #expect(everyMutation.allSatisfy { mutation in
            !registry.invalidations(by: mutation).contains(.fixed(.credibilityGradesList))
        })
        // A Source-page write reports its handles in `WriteEffects` and carries its rows, so the
        // mutation invalidates nothing.
        #expect(registry.invalidations(by: .wroteSourcePage(sourceId: "s1", writes: [])) == [])
    }

    /// A scope move (a note save) changes a row's last-updated time, not what
    /// the lists or detail pages show, so it invalidates nothing; the session
    /// patches the row from the write's activity.
    @Test func handleScopesInvalidateNothing() {
        let project = ProjectKey(projectDir: projectDir)
        let session = makeSession()
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .person), value: CatalogListRows<CatalogPersonSummary>())
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .event), value: CatalogListRows<CatalogEventSummary>())
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .place), value: CatalogListRows<CatalogPlaceSummary>())
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .organization), value: CatalogListRows<CatalogOrganizationSummary>())
        let detailKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let otherKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e2")
        session.setQueryValue(detailKey, value: CatalogConclusionDetail(entity: entity("e1"), fields: []))
        session.setQueryValue(otherKey, value: CatalogConclusionDetail(entity: entity("e2"), fields: []))
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(handleScopes: ["e1"])).isEmpty)
        // A write that changed e1 revalidates e1's detail, not e2's; the lists merge e1's row
        // through a `.run` refresh, so they are not revalidated.
        let effects = CatalogWriteEffects(handles: ["e1"], handleScopes: ["e1", "e2"])
        #expect(session.revalidatedKeys(for: effects) == [detailKey])
    }

    private func entity(_ id: String) -> CatalogCanonicalEntity {
        CatalogCanonicalEntity(id: id, ref: "PER-\(id)", subjectTypeID: "t", label: "")
    }

    /// Adding vocabulary no longer disturbs open Source pages: the page reads the
    /// shared lists, so there is nothing stale on it to refetch.
    @Test func addingVocabularyLeavesCachedSourcePagesAlone() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let fieldsKey = CatalogQueryKey.metadataFieldsList(project: project)

        // The fields list is read on the Source page, so it is visible there and reloads at once.
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", title: "Alpha"
        ))
        #expect(session.visibleKeys.contains(fieldsKey))
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        let fieldsHandle: QueryHandle<[CatalogMetadataField]> = session.query(fieldsKey)
        await waitForQuery(workspaceHandle)
        await waitForQuery(fieldsHandle)
        await session.settleWrites()
        store.heldCatalogProjectDir = nil

        store.fieldsByProject[projectDir]?.append(
            CatalogMetadataField(
                id: "f2", key: "folio", origin: "user", label: "Folio", dataType: "text", description: ""
            )
        )
        // The field arrives with its create mutation, as `MetadataModel` applies it.
        session.apply(
            CatalogWriteEffects(lists: [.sourceVocabulary]),
            .createdMetadataField(catalogMetadataField("f2", label: "Folio", key: "folio"))
        )
        await waitForQuery(fieldsHandle)
        #expect(fieldsHandle.value?.map(\.label) == ["Author", "Folio"])
        #expect(workspaceHandle.isFetching == false)

        // Every load the apply started has finished before the count resets, so the check
        // below sees only what the re-query does.
        await session.settleWrites()

        // The page is untouched — re-querying it opens no catalog.
        store.heldCatalogProjectDir = nil
        let _: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        await Task.yield()
        #expect(store.heldCatalogProjectDir == nil)
    }

    /// A relabel reports `field_boards` for the field: the cached Source pages whose boards hold it
    /// go stale (reload on screen) and the others do not, and the mutation invalidates nothing.
    @Test func aRelabelReloadsOnlyThePagesThatShowIt() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        let author = catalogMetadataField("f1", label: "Author", key: "author")
        let folio = catalogMetadataField("f2", label: "Folio", key: "folio")
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [catalogMetadataEntry(author, suggested: true)]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s2")] = [catalogMetadataEntry(folio, suggested: true)]
        let relabel = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["f1"])], lists: [.sourceVocabulary]
        )
        let renamed = catalogMetadataField("f1", label: "Author name", key: "author")

        // Hidden: only the page that holds the field goes stale, and reloads with the new label.
        let session = makeSession(store: store)
        let project = session.projectKey
        let firstKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let secondKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s2")
        let first: QueryHandle<CatalogSourceWorkspace> = session.query(firstKey)
        let second: QueryHandle<CatalogSourceWorkspace> = session.query(secondKey)
        await waitForQuery(first)
        await waitForQuery(second)
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [catalogMetadataEntry(renamed, suggested: true)]
        session.apply(relabel, .updatedMetadataField(renamed))
        #expect(first.isStale)
        #expect(!second.isStale)
        let _: QueryHandle<CatalogSourceWorkspace> = session.query(firstKey)
        await waitForQuery(first)
        #expect(first.value?.metadata.first?.field.label == "Author name")

        // On screen: the page reloads once.
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [catalogMetadataEntry(author, suggested: true)]
        let shown = makeSession(store: store)
        shown.apply(location: .sourcePage(sourceId: "s1"))
        await shown.settleWrites()
        let calls = store.getSourceWorkspaceCalls
        shown.apply(relabel, .updatedMetadataField(renamed))
        await shown.settleWrites()
        #expect(store.getSourceWorkspaceCalls == calls + 1)
    }

    /// The Citation lists follow `field_boards` the same way: the list whose rows' boards hold the
    /// field goes stale, the other does not.
    @Test func aRelabelStalesOnlyTheCitationListsThatShowIt() async {
        let store = FakeStore()
        seedStore(store)
        store.metadataByOwner[MetadataOwner(level: .citation, id: "c1")] = [
            catalogMetadataEntry(catalogMetadataField("f1", label: "Author", key: "author"), suggested: true),
        ]
        let session = makeSession(store: store)
        let list = await warmedCitationList(session, store)

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["f2"])]))
        #expect(!list.isStale)
        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["f1"])]))
        #expect(list.isStale)
    }

    /// A field named only as an option of a needed head's requirement is on a board too: the head's
    /// mark draws its label, so a relabel of it stales the page and the list.
    @Test func aRelabelReachesAFieldNamedOnlyAsAnOption() async {
        let store = FakeStore()
        seedStore(store)
        let fieldA = catalogMetadataField("fA", label: "Author", key: "author")
        let fieldB = catalogMetadataField("fB", label: "Editor", key: "editor")
        let requirement = CatalogCitationRequirement(
            need: .needed, metElsewhere: false,
            alternatives: [CatalogCitationOption(level: nil, field: fieldB, builtin: nil)]
        )
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [
            catalogMetadataEntry(fieldA, requirement: requirement),
        ]
        store.metadataByOwner[MetadataOwner(level: .citation, id: "c1")] = [
            catalogMetadataEntry(fieldA, requirement: requirement),
        ]
        let session = makeSession(store: store)
        let project = session.projectKey
        let page: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
        await waitForQuery(page)
        let list = await warmedCitationList(session, store)

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["fB"])]))
        #expect(page.isStale)
        #expect(list.isStale)
    }

    /// The date requirement alone can name a field of a Source's board: a relabel of a field that
    /// only it names stales the page.
    @Test func aRelabelReachesAFieldNamedOnlyByTheDateRequirement() async {
        let store = FakeStore()
        seedStore(store)
        store.dateRequirementBySource["s1"] = CatalogCitationRequirement(
            need: .needed, metElsewhere: false,
            alternatives: [CatalogCitationOption(level: nil, field: catalogMetadataField("fB", label: "Editor", key: "editor"), builtin: nil)]
        )
        let session = makeSession(store: store)
        let page: QueryHandle<CatalogSourceWorkspace> = session.query(
            .sourceWorkspace(project: session.projectKey, sourceId: "s1")
        )
        await waitForQuery(page)

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["fB"])]))
        #expect(page.isStale)
    }

    /// The Metadata fields list patches its own writes: a create appends its row once, an update
    /// replaces it (and adds nothing for a field the list lacks), and a delete's effects drop it,
    /// each with no read.
    @Test func metadataFieldsListPatchesItsRows() async {
        let store = FakeStore()
        seedStore(store)
        store.fieldsByProject[projectDir] = [catalogMetadataField("f1", label: "Author"), catalogMetadataField("f2", label: "Date")]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.metadataFieldsList(project: session.projectKey)
        let handle: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await waitForQuery(handle)
        let reads = store.script.calls(CoreMethod.listMetadataFields).count
        let f3 = catalogMetadataField("f3", label: "Album")

        session.apply(.empty, .createdMetadataField(f3))
        #expect(handle.value?.map(\.id) == ["f1", "f2", "f3"])
        session.apply(.empty, .createdMetadataField(f3))
        #expect(handle.value?.map(\.id) == ["f1", "f2", "f3"])
        session.apply(.empty, .updatedMetadataField(catalogMetadataField("f1", label: "Writer")))
        #expect(handle.value?.map(\.label) == ["Writer", "Date", "Album"])
        session.apply(.empty, .updatedMetadataField(catalogMetadataField("f9", label: "Nine")))
        #expect(handle.value?.map(\.id) == ["f1", "f2", "f3"])
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: ["f2"])]))
        #expect(handle.value?.map(\.id) == ["f1", "f3"])
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: ["f9"])]))
        #expect(handle.value?.map(\.id) == ["f1", "f3"])
        await session.settleWrites()
        #expect(store.script.calls(CoreMethod.listMetadataFields).count == reads)
    }

    /// A field delete reaches the boards that hold the field through the write's effects alone:
    /// the Source pages and Citation lists whose boards show it go stale, the others do not, and a
    /// write that only reports `source_vocabulary` stales neither.
    @Test func aFieldDeleteStalesTheBoardsThroughItsEffects() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        func warm() async -> (WorkspaceSession, QueryHandle<CatalogSourceWorkspace>, QueryHandle<CatalogSourceWorkspace>, QueryHandle<[CatalogListedCitation]>) {
            let session = makeSession(store: store)
            let project = session.projectKey
            let first: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
            let second: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s2"))
            await waitForQuery(first)
            await waitForQuery(second)
            let list = await warmedCitationList(session, store)
            return (session, first, second, list)
        }
        let field = catalogMetadataField("f1", label: "Author", key: "author")
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [catalogMetadataEntry(field, suggested: true)]
        store.metadataByOwner[MetadataOwner(level: .citation, id: "c1")] = [catalogMetadataEntry(field, suggested: true)]

        let (session, first, second, list) = await warm()
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: ["f1"])]))
        #expect(first.isStale)
        #expect(list.isStale)
        #expect(!second.isStale)

        let (other, otherFirst, otherSecond, otherList) = await warm()
        other.apply(CatalogWriteEffects(lists: [.sourceVocabulary]))
        #expect(!otherFirst.isStale && !otherSecond.isStale && !otherList.isStale)
    }

    /// Suggestions embed a whole field row, so a relabel reaches types the edit
    /// never named: every cached list follows `source_vocabulary`.
    @Test func fieldRelabelInvalidatesEveryCachedSuggestionList() async {
        let store = FakeStore()
        seedStore(store)
        let first = store.suggestionsByType["t1"]
        store.suggestionsByType["t2"] = first
        let session = makeSession(store: store)
        let project = session.projectKey
        let firstKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        let secondKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t2")

        let firstHandle: QueryHandle<[CatalogTypeSuggestion]> = session.query(firstKey)
        let secondHandle: QueryHandle<[CatalogTypeSuggestion]> = session.query(secondKey)
        await waitForQuery(firstHandle)
        await waitForQuery(secondHandle)

        let renamed = CatalogTypeSuggestion(
            field: CatalogMetadataField(
                id: "f1", key: "author", origin: "user", label: "Author name",
                dataType: "text", description: ""
            ),
            sortOrder: 0
        )
        store.suggestionsByType["t1"] = [renamed]
        store.suggestionsByType["t2"] = [renamed]
        session.apply(CatalogWriteEffects(lists: [.sourceVocabulary]), .updatedMetadataField(catalogMetadataField("f1", label: "Author")))

        let _: QueryHandle<[CatalogTypeSuggestion]> = session.query(firstKey)
        let _: QueryHandle<[CatalogTypeSuggestion]> = session.query(secondKey)
        await waitForQuery(firstHandle)
        await waitForQuery(secondHandle)
        #expect(firstHandle.value?.first?.field.label == "Author name")
        #expect(secondHandle.value?.first?.field.label == "Author name")
    }

    /// `usedBy` gates Delete on the Metadata page, and it moves whenever a
    /// Source, Artifact, Evidence graph or Citation gains or loses a value: the
    /// write reports `metadata_field_usage`. A visible list reloads at once.
    @Test func metadataFieldUsageRevalidatesAVisibleFieldsList() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: WorkspaceLocation(section: .metadata))
        let key = CatalogQueryKey.metadataFieldsList(project: session.projectKey)
        #expect(session.visibleKeys.contains(key))

        let handle: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.first?.usedBy == 0)

        store.fieldsByProject[projectDir]?[0].usedBy = 1
        session.apply(CatalogWriteEffects(lists: [.metadataFieldUsage]))
        await session.settleWrites()
        #expect(handle.value?.first?.usedBy == 1)
        #expect(!handle.isStale)
    }

    /// A hidden list is not read for a usage write (a Citation value save is
    /// one): it keeps its value, is marked stale, and reloads on the next query.
    @Test func metadataFieldUsageMarksAHiddenFieldsListStale() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.metadataFieldsList(project: session.projectKey)
        #expect(!session.visibleKeys.contains(key))
        #expect(session.registry.hiddenPolicy(key) == .markStale)

        let handle: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.first?.usedBy == 0)

        store.fieldsByProject[projectDir]?[0].usedBy = 1
        session.apply(CatalogWriteEffects(lists: [.metadataFieldUsage]))
        await session.settleWrites()
        #expect(handle.value?.first?.usedBy == 0)
        #expect(handle.isStale)

        let _: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.first?.usedBy == 1)
        #expect(!handle.isStale)
    }

    /// A Source create, delete or type change reports `source_type_usage`, which restates the
    /// types list's `usedBy`; a handle write's `counts` and a mutation do not.
    @Test func sourceTypeUsageRestatesTheTypesList() async {
        let store = FakeStore()
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t1", key: "book", origin: "user", label: "Book", description: "", usedBy: 2),
            CatalogSourceType(id: "t2", key: "census", origin: "user", label: "Census", description: ""),
        ]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourceTypesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSourceType]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.first { $0.id == "t1" }?.usedBy == 2)

        store.sourceTypesByProject[projectDir]?[0].usedBy = 1
        session.apply(CatalogWriteEffects(lists: [.sourceTypeUsage, .counts]))
        await session.settleWrites()
        #expect(handle.value?.first { $0.id == "t1" }?.usedBy == 1)

        store.sourceTypesByProject[projectDir]?[0].usedBy = 5
        session.apply(CatalogWriteEffects(lists: [.counts]))
        session.apply(.updatedSource(CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t2", title: "N", description: "")))
        await session.settleWrites()
        #expect(handle.value?.first { $0.id == "t1" }?.usedBy == 1)
    }

    /// T-11 (AC-2.5): a Source delete reports `source_holdings` and `deleted` for the Source: the
    /// Sources list drops the row with no read of any kind and no stale mark.
    @Test func deletedSourceLeavesTheListWithNoRead() async {
        let store = FakeStore()
        let s1 = CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: "")
        let s2 = CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        store.sourcesByProject[projectDir] = [s1, s2]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.map(\.id).sorted() == ["s1", "s2"])
        store.sourcesByProject[projectDir] = [s2]
        let callsBefore = store.listSourcesCalls

        session.apply(CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s1"])],
            deleted: [CatalogWriteEffectsDeleted(entity: .source, ids: ["s1"])],
            activity: CatalogActivity(revision: 7, at: "2026-01-01T00:00:00Z")
        ))
        await session.settleWrites()
        #expect(handle.value?.map(\.id) == ["s2"])
        #expect(!handle.isStale)
        #expect(store.listSourcesByIDCalls.isEmpty)
        #expect(store.listSourcesCalls == callsBefore)
    }

    /// T-8 (AC-3.1 to AC-3.3): a deleted handle leaves each cached Conclusion list through the write's
    /// `deleted` ids with no read, one of the lists off screen; a handle merged away, not deleted,
    /// is still re-read by id.
    @Test func aDeletedHandleLeavesEachConclusionListWithNoRead() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let project = session.projectKey
        func entity(_ id: String) -> CatalogCanonicalEntity {
            CatalogCanonicalEntity(id: id, ref: "R-\(id)", subjectTypeID: "t", label: "")
        }
        func rows<Row: CatalogConclusionRow>(_ make: (CatalogCanonicalEntity) -> Row) -> CatalogListRows<Row> {
            CatalogListRows(["h1", "h2"].map { make(entity($0)) })
        }
        func person(_ e: CatalogCanonicalEntity) -> CatalogPersonSummary { CatalogPersonSummary(entity: e, name: nil, nameValueCount: 0) }
        func event(_ e: CatalogCanonicalEntity) -> CatalogEventSummary {
            CatalogEventSummary(entity: e, title: CatalogEventTitle(rule: .ref, ref: e.ref))
        }
        func place(_ e: CatalogCanonicalEntity) -> CatalogPlaceSummary { CatalogPlaceSummary(entity: e, names: [], titleSource: .ref) }
        func organization(_ e: CatalogCanonicalEntity) -> CatalogOrganizationSummary {
            CatalogOrganizationSummary(entity: e, names: [], titleSource: .ref)
        }
        func reset() {
            session.setQueryValue(.conclusionList(project: project, kind: .person), value: rows(person))
            session.setQueryValue(.conclusionList(project: project, kind: .event), value: rows(event))
            session.setQueryValue(.conclusionList(project: project, kind: .place), value: rows(place))
            session.setQueryValue(.conclusionList(project: project, kind: .organization), value: rows(organization))
        }
        func ids() -> [[String]] {
            let persons: QueryHandle<CatalogListRows<CatalogPersonSummary>>? = session.queryHandle(.conclusionList(project: project, kind: .person))
            let events: QueryHandle<CatalogListRows<CatalogEventSummary>>? = session.queryHandle(.conclusionList(project: project, kind: .event))
            let places: QueryHandle<CatalogListRows<CatalogPlaceSummary>>? = session.queryHandle(.conclusionList(project: project, kind: .place))
            let orgs: QueryHandle<CatalogListRows<CatalogOrganizationSummary>>? = session.queryHandle(.conclusionList(project: project, kind: .organization))
            return [
                persons?.value?.map(\.id) ?? [], events?.value?.map(\.id) ?? [],
                places?.value?.map(\.id) ?? [], orgs?.value?.map(\.id) ?? [],
            ]
        }
        func reads() -> Int { store.script.calls(CoreMethod.listConclusionSummaries).count }

        // The Events list is the one on screen; the others are hidden.
        session.apply(location: .sectionRoot(.events))
        await session.settleWrites()
        reset()
        #expect(session.visibleKeys.contains(.conclusionList(project: project, kind: .event)))
        let before = reads()
        let deleted = CatalogWriteEffects(
            handles: ["h1"], deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["h1"])]
        )
        session.apply(deleted)
        await session.settleWrites()
        #expect(ids() == [["h2"], ["h2"], ["h2"], ["h2"]])
        #expect(reads() == before)
        session.apply(deleted)
        await session.settleWrites()
        #expect(ids() == [["h2"], ["h2"], ["h2"], ["h2"]])
        #expect(reads() == before)

        // `h1` merged into `h2`, not deleted: `h2` is re-read by id, and the deleted `h1` is not.
        reset()
        store.seededConclusionSummaries[.person] = [.person(person(entity("h1"))), .person(person(entity("h2")))]
        session.apply(CatalogWriteEffects(
            handles: ["h1", "h2"], deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["h1"])]
        ))
        await session.settleWrites()
        let personCalls = store.script.calls(CoreMethod.listConclusionSummaries)
            .map { $0.arguments(as: (kind: EvidencePrimaryKind, ids: [String]?).self) }
            .filter { $0.kind == .person }
        #expect(personCalls.map(\.ids) == [["h2"]])
        #expect(ids()[0] == ["h2"])
    }

    /// T-9 (D-6): `.excluding` is the first slot's ids less the second's, in the first's order.
    @Test func excludingSubtractsTheSecondSlot() {
        let slot = CatalogQueryFollows.excluding(.touchedHandles, .deleted(.handle))
        let both = CatalogWriteEffects(
            handles: ["h1", "h2"], deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["h1"])]
        )
        #expect(slot.ids(in: both) == ["h2"])
        #expect(slot.ids(in: CatalogWriteEffects(handles: ["h1", "h2"])) == ["h1", "h2"])
        #expect(!slot.isCatalogWide)
    }

    /// T-10 (AC-1.2, AC-1.3): a deleted Artifact or note leaves every cached Source page that holds
    /// it through the write's `deleted` ids, with no mutation and no read; a page that holds
    /// neither keeps its value and revision.
    @Test func deletedRowsLeaveEveryCachedSourcePage() async {
        let store = FakeStore()
        seedStore(store)
        store.sourcesByProject[projectDir]?.append(
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: "")
        )
        store.artifactsBySource["s1"] = [catalogArtifact("a1"), catalogArtifact("a2")]
        store.metadataByOwner[MetadataOwner(level: .artifact, id: "a1")] = [catalogMetadataEntry(author, "old")]
        let session = makeSession(store: store)
        let project = session.projectKey
        let first: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
        let second: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s2"))
        await waitForQuery(first)
        await waitForQuery(second)
        let note = CatalogSourceNote(id: "n1", sourceID: "s1", body: "First look", authorDisplayName: "A", createdAt: "")
        session.apply(.empty, .wroteSourcePage(sourceId: "s1", writes: [.note(note)]))
        await session.settleWrites()
        #expect(first.value?.artifacts.map(\.id) == ["a1", "a2"])
        #expect(first.value?.artifactMetadata["a1"] != nil)
        #expect(first.value?.notes == [note])
        let calls = store.getSourceWorkspaceCalls
        let secondBefore = second.value
        let secondRevision = second.revision

        func deleted(_ entity: CatalogDeletedEntity, _ ids: [String]) -> CatalogWriteEffects {
            CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: entity, ids: ids)])
        }
        var revision = first.revision
        session.apply(deleted(.artifact, ["a1"]))
        await session.settleWrites()
        #expect(first.value?.artifacts.map(\.id) == ["a2"])
        #expect(first.value?.artifactMetadata["a1"] == nil)
        #expect(first.revision == revision + 1)
        revision = first.revision
        session.apply(deleted(.sourceNote, ["n1"]))
        await session.settleWrites()
        #expect(first.value?.notes.isEmpty == true)
        #expect(first.revision == revision + 1)
        revision = first.revision
        session.apply(deleted(.artifact, ["nope"]))
        session.apply(deleted(.sourceNote, ["nope"]))
        await session.settleWrites()
        #expect(first.revision == revision)

        #expect(second.value == secondBefore)
        #expect(second.revision == secondRevision)
        #expect(store.getSourceWorkspaceCalls == calls)
    }

    /// T-16 (AC-1.4, D-13): a deleted Observation leaves its shown graph through the write's `deleted`
    /// ids; the empty `.wroteEvidenceGraph` names the graph, so none of it is read again.
    @Test func aDeletedObservationLeavesItsGraphWithNoRead() async throws {
        let (session, store, handle) = await shownGraph()
        let loads = store.listSubjectsGraphIDs.count
        #expect(handle.value?.observations.map(\.id) == ["o1", "o2"])

        session.apply(patchedG1DeletingO2, .wroteEvidenceGraph(graphId: "g-1", writes: []))
        await session.settleWrites()

        #expect(handle.value?.observations.map(\.id) == ["o1"])
        #expect(store.listSubjectsGraphIDs.count == loads)
        #expect(!handle.isStale)
    }

    /// T-10: a created Source type is appended to the warmed types list at once (a declared
    /// patch, no reload), and applying it again leaves one row.
    @Test func createdSourceTypePatchesTheTypesList() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourceTypesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSourceType]> = session.query(key)
        await waitForQuery(handle)
        let before = handle.value?.count ?? 0

        let row = CatalogSourceType(id: "t-new", key: "parish-register", origin: "user", label: "Parish register", description: "")
        session.apply(.empty, .createdSourceType(row))
        #expect(handle.value?.last == row)
        #expect(handle.value?.count == before + 1)
        #expect(!handle.isFetching)

        session.apply(.empty, .createdSourceType(row))
        #expect(handle.value?.filter { $0.id == "t-new" }.count == 1)
    }

    /// T-5 (D-3): a saved type replaces its row, a deleted type drops it, an unknown id is not
    /// appended, and neither write invalidates a key.
    @Test func updatedAndDeletedSourceTypePatchTheTypesList() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourceTypesList(project: session.projectKey)
        let book = CatalogSourceType(id: "t-book", key: "book", origin: "user", label: "Book", description: "")
        let census = CatalogSourceType(id: "t-census", key: "census", origin: "user", label: "Census", description: "")
        store.sourceTypesByProject[projectDir] = [book, census]
        let handle: QueryHandle<[CatalogSourceType]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value == [book, census])

        var renamed = census
        renamed.label = "Population census"
        session.apply(.empty, .updatedSourceType(renamed))
        #expect(handle.value == [book, renamed])

        let stranger = CatalogSourceType(id: "t-new", key: "map", origin: "user", label: "Map", description: "")
        session.apply(.empty, .updatedSourceType(stranger))
        #expect(handle.value == [book, renamed])

        // The engine reports a type delete as `deleted` and `metadata_field_usage`, so the row drops
        // with one patch and the types list, which does not follow that list, neither reloads nor goes stale.
        store.sourceTypesByProject[projectDir] = [renamed]
        let bookDeleted = CatalogWriteEffects(
            lists: [.metadataFieldUsage],
            deleted: [CatalogWriteEffectsDeleted(entity: .sourceType, ids: ["t-book"])]
        )
        #expect(CatalogQueryFollows.deleted(.sourceType).ids(in: bookDeleted) == ["t-book"])
        session.apply(bookDeleted)
        #expect(handle.value == [renamed])
        #expect(!handle.isStale)
        #expect(!handle.isFetching)
        session.apply(bookDeleted)
        #expect(handle.value == [renamed])
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .sourceType, ids: ["gone"])]))
        #expect(handle.value == [renamed])
        let registry = CatalogQueryRegistry.standard
        #expect(registry.invalidations(by: .updatedSourceType(renamed)).isEmpty)
    }

    /// A type delete reports `deleted` and `metadata_field_usage`, so a warmed field list, whose `usedBy` names the
    /// type in a citation format, is marked stale.
    @Test func sourceTypeDeleteMarksTheFieldsListStale() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = CatalogQueryKey.metadataFieldsList(project: session.projectKey)
        store.fieldsByProject[projectDir] = [catalogMetadataField("f1", label: "Author")]
        let handle: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await waitForQuery(handle)
        #expect(!handle.isStale)
        session.apply(CatalogWriteEffects(
            lists: [.metadataFieldUsage],
            deleted: [CatalogWriteEffectsDeleted(entity: .sourceType, ids: ["t-book"])]
        ))
        #expect(handle.isStale)
    }

    /// T-7 (D-7): a suggestion write patches the type's one key and the row's count with no load,
    /// leaves another type's key alone, and marks a cached Source page stale.
    @Test func wroteTypeSuggestionsPatchesTheListAndTheCount() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let publisher = CatalogMetadataField(
            id: "f2", key: "publisher", origin: "user", label: "Publisher", dataType: "text", description: ""
        )
        store.fieldsByProject[projectDir]?.append(publisher)
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t1", key: "book", origin: "user", label: "Book", description: ""),
            CatalogSourceType(id: "t2", key: "letter", origin: "user", label: "Letter", description: ""),
        ]
        store.suggestedFieldCounts["t1"] = 1
        let book: QueryHandle<[CatalogTypeSuggestion]> = session.query(
            .typeSuggestions(project: project, typeId: "t1")
        )
        let letter: QueryHandle<[CatalogTypeSuggestion]> = session.query(
            .typeSuggestions(project: project, typeId: "t2")
        )
        let types: QueryHandle<[CatalogSourceType]> = session.query(.sourceTypesList(project: project))
        let page: QueryHandle<CatalogSourceWorkspace> = session.query(.sourceWorkspace(project: project, sourceId: "s1"))
        await waitForQuery(book)
        await waitForQuery(letter)
        await waitForQuery(types)
        await waitForQuery(page)
        #expect(book.value?.map(\.field.id) == ["f1"])
        #expect(letter.value?.isEmpty == true)
        #expect(types.value?.first?.suggestedFieldCount == 1)
        let loads = store.listTypeSuggestionsTypeIDs.count
        #expect(!page.isStale)
        // A reload of the list would now read no types.
        store.sourceTypesByProject[projectDir] = []

        let edit = CatalogTypeSuggestionEdit(
            suggestions: [CatalogTypeSuggestion(field: publisher, sortOrder: 0)], suggestedFieldCount: 2
        )
        session.apply(.wroteTypeSuggestions(typeId: "t1", edit: edit))
        await session.settleWrites()

        #expect(book.value == edit.suggestions)
        #expect(letter.value?.isEmpty == true)
        #expect(types.value?.first?.suggestedFieldCount == 2)
        #expect(store.listTypeSuggestionsTypeIDs.count == loads)
        #expect(page.isStale)
    }

    /// F-1: the generic row patch appends a row the list lacks only when the mutation creates it (`createsRow`).
    @Test func aNonCreateSourceTypeMutationForAMissingRowAddsNothing() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourceTypesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSourceType]> = session.query(key)
        await waitForQuery(handle)
        let before = handle.value

        let row = CatalogSourceType(id: "t-new", key: "parish-register", origin: "user", label: "Parish register", description: "")
        let patch = CatalogQueryPatch.sourceTypeRow()
        let result = patch.apply(session, key, [], CatalogActivity(), .updatedSourceType(row))
        #expect(result == .unchanged)
        #expect(handle.value == before)
    }

    /// Moving a source to another type patches the list row for an instant repaint from the
    /// enriched row; the write's `source_boards` read then reloads the page, since the engine
    /// derives its suggested metadata rows from the type.
    @Test func aTypeChangePatchesTheRowThenReloadsItsPage() async {
        let store = FakeStore()
        seedStore(store)
        store.sourceTypesByProject[projectDir]?.append(
            CatalogSourceType(id: "t2", key: "photo", origin: "user", label: "Photo", description: "")
        )
        let session = makeSession(store: store)
        let project = session.projectKey
        let listKey = CatalogQueryKey.sourcesList(project: project)
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")

        let listHandle: QueryHandle<[CatalogSource]> = session.query(listKey)
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        await waitForQuery(listHandle)
        await waitForQuery(workspaceHandle)

        let moved = CatalogSource(
            id: "s1", ref: "SRC-1", sourceTypeID: "t2", title: "Alpha", description: ""
        )
        store.sourcesByProject[projectDir] = [moved]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [
            catalogMetadataEntry(author, suggested: true),
        ]
        session.apply(
            CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceBoards, ids: ["s1"])]),
            .updatedSource(moved)
        )

        // Patched synchronously: the list row needs no read.
        #expect(listHandle.value?.first?.sourceTypeID == "t2")
        #expect(workspaceHandle.isStale)

        let _: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        await waitForQuery(workspaceHandle)
        #expect(workspaceHandle.value?.source.sourceTypeID == "t2")
        #expect(workspaceHandle.value?.metadata.count == 1)
    }

    /// A catalog-wide slot reports one token when the write moved it.
    @Test func catalogWideSlotsReportOneToken() {
        #expect(CatalogQueryFollows.list(.propertyVocabulary).ids(in: CatalogWriteEffects(lists: [.propertyVocabulary])) == ["property_vocabulary"])
        #expect(CatalogQueryFollows.list(.propertyVocabulary).ids(in: CatalogWriteEffects(lists: [.propertyUsage])).isEmpty)
        #expect(CatalogQueryFollows.structure.ids(in: CatalogWriteEffects(structure: true)) == ["structure"])
        #expect(CatalogQueryFollows.structure.ids(in: CatalogWriteEffects(structure: false)).isEmpty)
        #expect(CatalogQueryFollows.list(.propertyVocabulary).isCatalogWide)
        #expect(CatalogQueryFollows.structure.isCatalogWide)
        #expect(!CatalogQueryFollows.touchedHandles.isCatalogWide)
    }

    /// The Properties workspace follows the vocabulary list and structure on its
    /// own descriptor, and revalidates when a write reports one; the used-by
    /// counts are on `.usedBy`, so a usage list moves none of it.
    @Test func propertiesWorkspaceFollowsListsAndStructure() {
        #expect(
            CatalogQueryKey.Kind.fixed(.propertiesWorkspace).descriptor.refreshes.map(\.follows)
                == [.list(.propertyVocabulary), .structure]
        )
        let session = makeSession()
        let key = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        session.setQueryValue(key, value: PropertiesSnapshot.empty)
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(lists: [.propertyVocabulary])) == [key])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(structure: true)) == [key])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(
            handles: ["e1"],
            evidenceGraphs: ["g-1"],
            reads: [
                CatalogWriteEffectsRead(read: .citations, ids: ["g-1"]),
                CatalogWriteEffectsRead(read: .evidenceGraphProgress, ids: ["g-1"]),
            ],
            lists: [.propertyUsage],
            summaryHandles: ["e2"]
        )).isEmpty)
    }

    private struct ListsAndStructureCase: CustomTestStringConvertible, Sendable {
        let name: String
        let lists: Set<CatalogList>
        let structure: Bool

        var testDescription: String { name }
    }

    nonisolated private static let listsAndStructureCases: [ListsAndStructureCase] = [
        ListsAndStructureCase(name: "property vocabulary", lists: [.propertyVocabulary], structure: false),
        ListsAndStructureCase(name: "structure alone", lists: [], structure: true),
        ListsAndStructureCase(name: "property vocabulary and structure", lists: [.propertyVocabulary], structure: true),
    ]

    @Test(arguments: listsAndStructureCases)
    private func listsAndStructureRevalidatePropertiesOnce(_ tc: ListsAndStructureCase) async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g1", sourceSurface: .graph, title: "Alpha"
        ))
        let key = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        #expect(session.visibleKeys.contains(key))
        let handle: QueryHandle<PropertiesSnapshot> = session.query(key)
        await waitForQuery(handle)
        let baseline = store.script.calls(CoreMethod.getPropertiesWorkspace).count

        session.apply(CatalogWriteEffects(lists: tc.lists, structure: tc.structure))
        await session.settleWrites()
        #expect(store.script.calls(CoreMethod.getPropertiesWorkspace).count == baseline + 1)
    }

    @Test func hiddenPropertiesWorkspaceIsMarkedStaleByAList() {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        session.setQueryValue(key, value: PropertiesSnapshot.empty)
        let baseline = store.script.calls(CoreMethod.getPropertiesWorkspace).count
        session.apply(CatalogWriteEffects(lists: [.propertyVocabulary]))
        let handle: QueryHandle<PropertiesSnapshot>? = session.queryHandle(key)
        #expect(handle?.isStale == true)
        #expect(store.script.calls(CoreMethod.getPropertiesWorkspace).count == baseline)
    }

    /// An Observation write reloads the graph once and leaves the Properties
    /// vocabulary settled: the used-by counts are their own key.
    @Test func observationWriteLeavesPropertiesWorkspaceSettled() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g1", sourceSurface: .graph, title: "Alpha"
        ))
        let propertiesKey = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        let graphKey = CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: "g1")
        let properties: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        let graph: QueryHandle<EvidenceGraphRows> = session.query(graphKey)
        await waitForQuery(properties)
        await waitForQuery(graph)
        let baseline = store.script.calls(CoreMethod.getPropertiesWorkspace).count

        session.apply(CatalogWriteEffects(evidenceGraphs: ["g1"], lists: [.propertyUsage]))
        #expect(graph.isFetching)
        #expect(!properties.isFetching && !properties.isStale)
        await session.settleWrites()
        #expect(store.script.calls(CoreMethod.getPropertiesWorkspace).count == baseline)
    }

    /// A used-by key follows only its own kind's usage list.
    @Test func usedByRefreshMatchesItsKind() async {
        let session = makeSession()
        let key = CatalogQueryKey.usedBy(project: session.projectKey, kind: .property)
        session.setQueryValue(key, value: [String: Int]())
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(lists: [.propertyUsage])) == [key])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(lists: [.sourceTypeUsage])).isEmpty)
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(lists: [.propertyVocabulary])).isEmpty)
    }

    /// The sidebar recount is not a cache key: no descriptor follows `counts`,
    /// and a catalog-wide slot reaches only a `.revalidate` refresh.
    @Test func noDescriptorFollowsCounts() {
        for kind in CatalogQueryKey.Kind.allCases {
            let descriptor = kind.descriptor
            #expect(!descriptor.refreshes.contains { $0.follows == .list(.counts) }, "\(kind)")
            for refresh in descriptor.refreshes {
                if case .run = refresh.action {
                    #expect(!refresh.follows.isCatalogWide, "\(kind)")
                }
            }
            #expect(!descriptor.patches.contains { $0.follows?.isCatalogWide == true }, "\(kind)")
        }
    }

    /// Warms one key of every kind a vocabulary family or the term read can
    /// reach, and of three it must not reach.
    private func warmedVocabularySession() -> (WorkspaceSession, [String: CatalogQueryKey]) {
        let session = makeSession()
        let project = session.projectKey
        let keys: [String: CatalogQueryKey] = [
            "sourceTypesList": .sourceTypesList(project: project),
            "metadataFieldsList": .metadataFieldsList(project: project),
            "typeSuggestions": .typeSuggestions(project: project, typeId: "t1"),
            "propertiesWorkspace": .propertiesWorkspace(project: project),
            "personsList": .conclusionList(project: project, kind: .person),
            "eventsList": .conclusionList(project: project, kind: .event),
            "placesList": .conclusionList(project: project, kind: .place),
            "organizationsList": .conclusionList(project: project, kind: .organization),
            "conclusionDetail": .conclusionDetail(project: project, entityId: "e1"),
            "personClaims": .personClaims(project: project, entityId: "e1"),
            "personFamily": .personFamily(project: project, entityId: "e1"),
            "personEvents": .personEvents(project: project, entityId: "e1"),
            "personRecordLinks": .personRecordLinks(project: project, entityId: "e1"),
            "propertyTerms(p1)": .propertyTerms(project: project, propertyId: "p1"),
            "propertyTerms(p2)": .propertyTerms(project: project, propertyId: "p2"),
            "sourceWorkspace": .sourceWorkspace(project: project, sourceId: "s1"),
            "evidenceGraph": .evidenceGraph(project: project, graphId: "g1"),
            "citationsByArtifact": .citationsByArtifact(project: project, graphId: "g1", artifactId: "a1"),
        ]
        session.setQueryValue(keys["sourceTypesList"]!, value: [CatalogSourceType]())
        session.setQueryValue(keys["metadataFieldsList"]!, value: [CatalogMetadataField]())
        session.setQueryValue(keys["typeSuggestions"]!, value: [CatalogTypeSuggestion]())
        session.setQueryValue(keys["propertiesWorkspace"]!, value: PropertiesSnapshot.empty)
        session.setQueryValue(keys["personsList"]!, value: CatalogListRows<CatalogPersonSummary>())
        session.setQueryValue(keys["eventsList"]!, value: CatalogListRows<CatalogEventSummary>())
        session.setQueryValue(keys["placesList"]!, value: CatalogListRows<CatalogPlaceSummary>())
        session.setQueryValue(keys["organizationsList"]!, value: CatalogListRows<CatalogOrganizationSummary>())
        session.setQueryValue(keys["conclusionDetail"]!, value: CatalogConclusionDetail(entity: entity("e1"), fields: []))
        session.setQueryValue(keys["personClaims"]!, value: CatalogPersonClaims())
        session.setQueryValue(keys["personFamily"]!, value: CatalogPersonFamily(units: []))
        session.setQueryValue(keys["personEvents"]!, value: CatalogPersonTimeline())
        session.setQueryValue(keys["personRecordLinks"]!, value: CatalogPersonRecordLinks())
        session.setQueryValue(keys["propertyTerms(p1)"]!, value: [CatalogPropertyTerm]())
        session.setQueryValue(keys["propertyTerms(p2)"]!, value: [CatalogPropertyTerm]())
        session.setQueryValue(keys["sourceWorkspace"]!, value: CatalogSourceWorkspace(
            source: CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
            notes: [], metadata: [], artifacts: [], credibility: nil
        ))
        session.setQueryValue(keys["evidenceGraph"]!, value: EvidenceGraphRows(
            graphId: "g1"
        ))
        session.setQueryValue(keys["citationsByArtifact"]!, value: [CatalogListedCitation]())
        return (session, keys)
    }

    private struct FamilyCase: CustomTestStringConvertible, Sendable {
        let name: String
        let effects: CatalogWriteEffects
        let reached: Set<String>

        var testDescription: String { name }
    }

    nonisolated private static let familyCases: [FamilyCase] = [
        FamilyCase(
            name: "source vocabulary",
            effects: CatalogWriteEffects(lists: [.sourceVocabulary]),
            reached: ["sourceTypesList", "typeSuggestions"]
        ),
        FamilyCase(
            name: "property vocabulary",
            effects: CatalogWriteEffects(lists: [.propertyVocabulary]),
            reached: [
                "propertiesWorkspace", "personsList", "eventsList", "placesList", "organizationsList",
                "conclusionDetail", "personClaims", "personFamily", "personEvents", "personRecordLinks",
            ]
        ),
        FamilyCase(
            name: "the term read of one Property",
            effects: CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .propertyTerms, ids: ["p1"])]),
            reached: ["propertyTerms(p1)"]
        ),
    ]

    /// T-5: each vocabulary family reaches exactly the keys that hold its
    /// labels, and a term write only its Property's term list. No family
    /// reaches a Source page or a canvas.
    @Test(arguments: familyCases)
    private func listFamiliesReachTheirKeys(_ tc: FamilyCase) {
        let (session, keys) = warmedVocabularySession()
        let reached = Set(session.revalidatedKeys(for: tc.effects))
        #expect(reached == Set(tc.reached.map { keys[$0]! }))
    }

    /// T-6: no remaining mutation reaches a Conclusion key; Conclusion keys
    /// follow their effects.
    @Test func noMutationReachesAConclusionKey() {
        let registry = CatalogQueryRegistry.standard
        let source = CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "", title: "T", description: "")
        let conclusionKinds = Set<CatalogQueryKey.Kind>([
            .fixed(.conclusionDetail), .fixed(.personClaims), .fixed(.personFamily), .fixed(.personEvents), .fixed(.personRecordLinks),
        ]).union(Self.conclusionListKinds)
        let mutations: [CatalogMutation] = [
            .updatedSource(source),
            .createdMetadataField(catalogMetadataField("f2", label: "Date")),
            .updatedMetadataField(catalogMetadataField("f1", label: "Author")),
            .wroteTypeSuggestions(typeId: "t1", edit: CatalogTypeSuggestionEdit(suggestions: [], suggestedFieldCount: 0)),
            .wroteSourcePage(sourceId: "s1", writes: []),
        ]
        for mutation in mutations {
            for kind in registry.invalidations(by: mutation) {
                #expect(!conclusionKinds.contains(kind), "\(mutation) \(kind)")
            }
        }
    }

    @Test func evidenceGraphsListLoadsFromStore() async throws {
        let store = FakeStore()
        let graph = CatalogEvidenceGraph(
            id: "g1", ref: "GPH-AAAAA", sourceID: "s1", name: "Default", description: "", artifactIDs: ["a1"]
        )
        store.evidenceGraphsByProject[projectDir] = [graph]
        let session = makeSession(store: store)
        let handle: QueryHandle<[CatalogEvidenceGraph]> = session.query(
            .evidenceGraphsList(project: session.projectKey)
        )
        await waitForQuery(handle)
        #expect(handle.value == [graph])
    }

    /// T-14: a hidden graph canvas and a hidden Source page go stale; they do not reload.
    @Test func graphAndSourcePageKeysMarkStaleWhenHidden() {
        let project = ProjectKey(projectDir: projectDir)
        let registry = CatalogQueryRegistry.standard
        #expect(registry.hiddenPolicy(.evidenceGraph(project: project, graphId: "g-1")) == .markStale)
        #expect(registry.hiddenPolicy(.sourceWorkspace(project: project, sourceId: "s1")) == .markStale)
    }

    @Test func evidenceGraphsListMarksStaleWhenHidden() {
        let project = ProjectKey(projectDir: projectDir)
        #expect(CatalogQueryRegistry.standard.hiddenPolicy(.evidenceGraphsList(project: project)) == .markStale)
    }

    /// The Persons list, the detail and the four Person sections load what the store seeds, as given;
    /// an id the store holds nothing for is the engine's coded not-found, for every per-entity read.
    @Test func personKeysLoadWhatTheStoreSeeds() async throws {
        let store = FakeStore()
        let session = makeSession(store: store)
        let project = session.projectKey
        func check<Value: Equatable & Sendable>(_ key: CatalogQueryKey, _ seed: Value) async {
            let handle: QueryHandle<Value> = session.query(key)
            await waitForQuery(handle)
            #expect(handle.value == seed, "\(key)")
        }

        let person = CatalogCanonicalEntity(id: "e2", ref: "PER-2", subjectTypeID: "t-person", label: "")
        let first = CatalogPersonSummary(entity: person, name: nil, nameValueCount: 0)
        let second = CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: "e3", ref: "PER-3", subjectTypeID: "t-person", label: ""),
            name: nil, nameValueCount: 0
        )
        store.seededConclusionSummaries[.person] = [second, first].map { .person($0) }
        let list: CatalogListRows<CatalogPersonSummary> = [second, first]
        await check(.conclusionList(project: project, kind: .person), list)

        let detail = CatalogConclusionDetail(entity: person, fields: [], memberCount: 2)
        store.seededConclusionDetails["e1"] = detail
        await check(.conclusionDetail(project: project, entityId: "e1"), detail)

        let group = CatalogPersonClaimGroup(
            sourceID: "s1", sourceRef: "SRC-1", title: "Alpha", sourceTypeID: "t1", claims: []
        )
        store.seededPersonClaims["e1"] = [group]
        await check(.personClaims(project: project, entityId: "e1"), CatalogPersonClaims(groups: [group]))

        let family = CatalogPersonFamily(units: [
            CatalogFamilyUnit(
                kind: .partner,
                partners: [CatalogFamilyMember(
                    person: first,
                    link: CatalogFamilyLink(
                        recorded: false,
                        associationIDs: ["a1"],
                        implied: [CatalogKinshipShape(pattern: .marriageSpouses, pivotID: "m1")]
                    )
                )],
                children: []
            ),
        ])
        store.seededPersonFamilies["e1"] = family
        await check(.personFamily(project: project, entityId: "e1"), family)

        let event = CatalogCanonicalEntity(id: "ev1", ref: "EVT-1", subjectTypeID: "t-event", label: "")
        let witness = CatalogConclusionValue.term(id: "r1", key: "witness", label: "Witness", origin: CatalogOrigin.provenencia)
        let timeline = CatalogPersonTimeline(
            events: [
                CatalogPersonEvent(
                    event: CatalogEventSummary(entity: event, title: CatalogEventTitle(rule: .ref, ref: "EVT-1")),
                    roles: [witness],
                    participants: [CatalogEventParticipant(person: first, roles: [witness])],
                    span: CatalogTimelineSpan(from: 1880, to: 1881, openStart: true, openEnd: false)
                ),
                CatalogPersonEvent(
                    event: CatalogEventSummary(entity: event, title: CatalogEventTitle(rule: .ref, ref: "EVT-2")),
                    roles: [],
                    participants: []
                ),
            ],
            birth: CatalogLifeMarker(eventId: nil, place: .before(eventId: "ev1")),
            death: CatalogLifeMarker(eventId: "ev1", place: nil)
        )
        store.seededPersonEvents["e1"] = timeline
        await check(.personEvents(project: project, entityId: "e1"), timeline)
        #expect(timeline.events.map(\.dated) == [true, false])
        #expect(CatalogPersonTimeline().birth == CatalogLifeMarker(eventId: nil, place: nil))
        #expect(CatalogPersonTimeline().death == CatalogLifeMarker(eventId: nil, place: nil))

        let links = CatalogPersonRecordLinks(
            graphs: [
                CatalogRecordLinksGraph(graphID: "g1", graphRef: "EG-1", graphName: "Default", sourceID: "s1", sourceTitle: "A"),
                CatalogRecordLinksGraph(graphID: "g2", graphRef: "", graphName: "Default", sourceID: "s2", sourceTitle: "B"),
            ],
            pairs: [CatalogRecordLinksPair(
                graphAID: "g1", graphBID: "g2",
                lines: [CatalogRecordLink(entityID: "e2", strength: .weak), CatalogRecordLink(entityID: "e3", strength: .strong)]
            )]
        )
        store.seededPersonRecordLinks["e1"] = links
        await check(.personRecordLinks(project: project, entityId: "e1"), links)
        #expect(store.heldCatalogProjectDir == projectDir)

        // An empty claims list is a Person with none; an id no test seeded is unknown to every read.
        store.seededPersonClaims["e2"] = []
        #expect(try await store.listPersonClaims(projectDir: projectDir, entityID: "e2").groups.isEmpty)
        let reads: [(String, () async throws -> Void)] = [
            ("detail", { _ = try await store.getConclusionDetail(projectDir: projectDir, entityID: "e9") }),
            ("claims", { _ = try await store.listPersonClaims(projectDir: projectDir, entityID: "e9") }),
            ("family", { _ = try await store.getPersonFamily(projectDir: projectDir, entityID: "e9") }),
            ("events", { _ = try await store.listPersonEvents(projectDir: projectDir, entityID: "e9") }),
            ("record links", { _ = try await store.getPersonRecordLinks(projectDir: projectDir, entityID: "e9") }),
        ]
        for (name, read) in reads {
            do {
                try await read()
                Issue.record("\(name) answered for an id no test seeded")
            } catch {
                #expect((error as? CoreInvokeError)?.engineCode == .conclusionNotFound, "\(name)")
            }
        }
        #expect(
            FakeStore.conclusionNotFound.localizedDescription
                == "This record no longer exists. It may have been merged into another."
        )
    }

    /// A write that touches a handle revalidates each per-entity key through its own handle, the
    /// value being empty or not; the key is marked stale while hidden.
    @Test func personKeysFollowTheirOwnHandle() {
        func check<Value: Sendable>(_ kind: CatalogQueryKey.Kind, _ make: (ProjectKey) -> CatalogQueryKey, empty: Value) {
            let session = makeSession()
            let key = make(session.projectKey)
            session.setQueryValue(key, value: empty)
            #expect(session.revalidatedKeys(for: CatalogWriteEffects(handles: ["e1"])) == [key], "\(kind)")
            #expect(key.kind == kind)
            #expect(CatalogQueryRegistry.standard.hiddenPolicy(key) == .markStale, "\(kind)")
            #expect(kind.descriptor.refreshes.map(\.follows) == [
                .touchedHandles, .evidenceGraphs, .reads(.sourceRecords), .touchedHandles, .list(.propertyVocabulary),
            ], "\(kind)")
        }
        let entity = CatalogCanonicalEntity(id: "e1", ref: "PER-1", subjectTypeID: "t", label: "")
        check(.fixed(.conclusionDetail), { .conclusionDetail(project: $0, entityId: "e1") },
              empty: CatalogConclusionDetail(entity: entity, fields: [], memberCount: 0))
        check(.fixed(.personClaims), { .personClaims(project: $0, entityId: "e1") }, empty: CatalogPersonClaims())
        check(.fixed(.personFamily), { .personFamily(project: $0, entityId: "e1") }, empty: CatalogPersonFamily(units: []))
        check(.fixed(.personEvents), { .personEvents(project: $0, entityId: "e1") }, empty: CatalogPersonTimeline())
        check(.fixed(.personRecordLinks), { .personRecordLinks(project: $0, entityId: "e1") }, empty: CatalogPersonRecordLinks())
    }

    /// A write that names a graph or Source the value holds, or the Person's own handle,
    /// revalidates the cached `personRecordLinks` key; a write that names only a
    /// handle and a graph it does not hold does not, and a Source's activity
    /// without its words does not either. The key is marked stale while hidden.
    @Test func personRecordLinksRevalidate() {
        let session = makeSession()
        let project = session.projectKey
        let key = CatalogQueryKey.personRecordLinks(project: project, entityId: "e1")
        session.setQueryValue(key, value: CatalogPersonRecordLinks(
            graphs: [
                CatalogRecordLinksGraph(graphID: "g1", graphRef: "", graphName: "", sourceID: "s1", sourceTitle: ""),
                CatalogRecordLinksGraph(graphID: "g2", graphRef: "", graphName: "", sourceID: "s2", sourceTitle: ""),
            ],
            inputs: CatalogPageInputs(handles: ["e1"], evidenceGraphs: ["g1", "g2"], sources: ["s1", "s2"])
        ))
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g1"])) == [key])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(handles: ["e1"])) == [key])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(handles: ["e7"], evidenceGraphs: ["g9"])).isEmpty)
        let words = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceRecords, ids: ["s1"])])
        #expect(session.revalidatedKeys(for: words) == [key])
        let otherWords = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceRecords, ids: ["s9"])])
        #expect(session.revalidatedKeys(for: otherWords).isEmpty)
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(sourceScopes: ["s1"])).isEmpty)
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(lists: [.propertyVocabulary])).contains(key))
        #expect(key.kind == .fixed(.personRecordLinks))
        #expect(key.project == project)
        #expect(CatalogQueryRegistry.standard.hiddenPolicy(key) == .markStale)
        #expect(
            CatalogQueryKey.Kind.fixed(.personRecordLinks).descriptor.refreshes.map(\.follows)
                == [.touchedHandles, .evidenceGraphs, .reads(.sourceRecords), .touchedHandles, .list(.propertyVocabulary)]
        )
    }
}

@Suite(.serialized)
@MainActor
struct ProvenanceSheetKeyTests {
    private let projectKey = ProjectKey(projectDir: "/tmp/provenance-sheet-key.provenencia")

    /// T-7 (D-3, D-4): the key's ids keep the row's pairs in order, tagged, and the request reads back; a write
    /// reaching the value's Sources reloads it.
    @Test func provenanceSheetKeyKeepsOrderAndFollowsInputs() async {
        let pairs = [("b", "x"), ("a", "y"), ("b", "x"), ("", "z"), ("c", "")].map {
            CatalogProvenancePair(ownerID: $0.0, propertyID: $0.1)
        }
        let key = CatalogQueryKey.provenanceSheet(project: projectKey, request: .fields(pairs))
        #expect(key.ids == ["fields", "b", "x", "a", "y"])
        #expect(key.provenanceRequest == .fields([
            CatalogProvenancePair(ownerID: "b", propertyID: "x"), CatalogProvenancePair(ownerID: "a", propertyID: "y"),
        ]))
        let life = CatalogQueryKey.provenanceSheet(project: projectKey, request: .derived(personID: "P", kind: .deathPlace))
        #expect(life.ids == ["life", "P", "death_place"])
        #expect(life.provenanceRequest == .derived(personID: "P", kind: .deathPlace))
        #expect(life != CatalogQueryKey.provenanceSheet(project: projectKey, request: .derived(personID: "P", kind: .birthPlace)))

        let store = FakeStore()
        store.provenanceRecordsReplies = [key.provenanceRequest: CatalogProvenanceSheetRead(
            citations: ["a": renderedCitation("a")], inputs: CatalogPageInputs(sources: ["s1"])
        )]
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let handle: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await waitForQuery(handle)
        #expect(store.script.calls(CoreMethod.getProvenanceRecords).map { $0.arguments(as: CatalogProvenanceRequest.self) } == [key.provenanceRequest])
        #expect(handle.value?.citations.count == 1)

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceRecords, ids: ["s1"])]))
        await session.settleWrites()
        #expect(store.script.calls(CoreMethod.getProvenanceRecords).count == 2)
    }
}

@Suite
struct CatalogWriteEffectsDeletedTests {
    @Test func deletedHandlesReadsTheHandleEntry() {
        let effects = CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["a", "b"])])
        #expect(effects.deletedHandles == ["a", "b"])
    }

    @Test func deletedHandlesIsEmptyWithoutAnEntry() {
        #expect(CatalogWriteEffects().deletedHandles.isEmpty)
    }
}
