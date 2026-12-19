import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized, .tempFolders)
@MainActor
struct PromoteModelTests {
    private let projectDir = "/tmp/promote-model.provenencia"
    private let sourceID = "src-1"
    private let graphID = "g-1"

    private func subject(_ id: String, ref: String, label: String) -> CatalogSubject {
        CatalogSubject(id: id, ref: ref, sourceID: sourceID, subjectTypeID: "type-person", label: label, description: "")
    }

    private func store(subjects: [CatalogSubject]) -> FakeStore {
        let store = FakeStore()
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "type-person", key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        store.subjectsByGraph[graphID] = subjects
        for (index, subject) in subjects.enumerated() {
            store.subjectPositionsBySubject[subject.id] = CatalogSubjectPosition(
                subjectID: subject.id, gridX: 0, gridY: Int64(index * 2)
            )
        }
        return store
    }

    private func row(_ id: String, handleID: String) -> CatalogPromoteGraphAlignmentRow {
        CatalogPromoteGraphAlignmentRow(
            subjectID: id, kind: "person", target: .handle, handleID: handleID, handleRef: "PER-\(handleID)",
            alternatives: [
                CatalogPromoteGraphAlignmentAlternative(handleID: "other", handleRef: "PER-OTHER"),
            ],
            conflictWithFixed: false, possibleDuplicate: false
        )
    }

    private func model(store: FakeStore, subjectID: String, graphID: String? = nil, mapAll: Bool = false) -> PromoteModel {
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let entry = PromoteEntry(location: .promote(
            sourceId: sourceID, graphId: graphID ?? self.graphID, subjectId: subjectID, kind: .person, ref: "CPR-1", title: "James", sourceTitle: "Census",
            mapAll: mapAll
        ))!
        let model = PromoteModel(entry: entry, session: session, store: store, userID: "user-1")
        let _: QueryHandle<EvidenceGraphRows> = session.query(model.graphKey)
        let _: QueryHandle<PropertiesSnapshot> = session.query(model.propertiesKey)
        let _: QueryHandle<[CatalogConnectRule]> = session.query(model.rulesKey)
        return model
    }

    @Test func sectionsFollowThePaletteOrderTheEngineSends() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        for key in ["place", "event"] {
            store.subjectTypesByProject[projectDir]?.append(CatalogSubjectType(
                id: "type-\(key)", key: key, origin: "provenencia", label: key.capitalized,
                description: "", refPrefix: key.prefix(3).uppercased(), candidateRefPrefix: "C\(key.prefix(2).uppercased())"
            ))
        }
        store.subjectTypePresentations = [
            "place": catalogSubjectTypePresentation("place", sort: 0),
            "person": catalogSubjectTypePresentation("person", sort: 1),
            "event": catalogSubjectTypePresentation("event", sort: 2),
        ]
        let model = model(store: store, subjectID: "a")
        _ = await model.session.readyValue(model.propertiesKey) as PropertiesSnapshot?
        #expect(model.sectionKinds == [.place, .person, .event])
    }

    @Test func sectionsAreEveryKindUntilThePropertiesLoad() {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let entry = PromoteEntry(location: .promote(
            sourceId: sourceID, graphId: graphID, subjectId: "a", kind: .person, ref: "CPR-A", title: "Ada", sourceTitle: "Census"
        ))!
        let model = PromoteModel(entry: entry, session: session, store: store, userID: "user-1")
        #expect(model.sectionKinds == EvidencePrimaryKind.allCases)
    }

    @Test func aPageWithoutItsGraphSaysSoInsteadOfLookingEmpty() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let entry = PromoteEntry(location: .promote(
            sourceId: sourceID, graphId: graphID, subjectId: "a", kind: .person, ref: "CPR-A", title: "Ada", sourceTitle: "Census"
        ))!
        struct Boom: Error {}
        store.listSubjectsError = Boom()
        let model = PromoteModel(entry: entry, session: session, store: store, userID: "user-1")
        await model.load()
        #expect(model.loadError == L10n.string(L10n.Promote.graphUnavailable))
        #expect(model.flow.rows.isEmpty)
        #expect(model.canFinish == false)
    }

    /// T-7 (AC-2.3, D-8): a Properties list that did not load leaves the page waiting with no
    /// error of its own, no rows, Done unavailable and no proposal asked for.
    @Test func aFailedPropertiesReadWaitsWithNoLoadError() async {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: Boom())
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.loadError == nil)
        #expect(model.unloadedLists == [.properties])
        #expect(model.flow.rows.isEmpty)
        #expect(!model.canFinish)
        #expect(!store.recordedCalls.contains { $0.hasPrefix("proposePromoteGraphAlignment") })
    }

    @Test func aPageOfADeletedGraphLeavesWithANotice() async {
        let store = store(subjects: [])
        store.evidenceGraphsByProject[projectDir] = []
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let entry = PromoteEntry(location: .promote(
            sourceId: sourceID, graphId: graphID, subjectId: "a", kind: .person, ref: "CPR-A", title: "Ada", sourceTitle: "Census"
        ))!
        let model = PromoteModel(entry: entry, session: session, store: store, userID: "user-1")
        #expect(model.goneNotice == nil)
        await model.load()
        let _: [CatalogEvidenceGraph]? = await session.readyValue(session.evidenceGraphsKey)
        #expect(model.goneNotice == L10n.string(L10n.EvidenceGraph.goneNotice))
    }

    @Test func opensOnTheClickedSubjectThenMapsTheRest() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.flow.visibleRows.map(\.subjectID) == ["a"])
        model.mapRest()
        #expect(model.flow.visibleRows.map(\.subjectID) == ["a", "b"])
    }

    @Test func theProposalCarriesThePagesScope() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e1")])]
        let one = model(store: store, subjectID: "a")
        await one.load()
        #expect(store.lastPromoteOnlySubjectID == "a")

        let all = model(store: store, subjectID: "a", mapAll: true)
        await all.load()
        #expect(store.lastPromoteOnlySubjectID == nil)
    }

    @Test func mappingTheRestProposesAgain() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = storeWithABridge(subjects)
        func connection(_ outcome: PromoteConnectionOutcome, waiting: String = "") -> CatalogPromoteGraphAlignmentConnection {
            CatalogPromoteGraphAlignmentConnection(bridgeSubjectID: "br", outcome: outcome, waitingSubjectID: waiting)
        }
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(
                revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e2")],
                connections: [connection(.notOnPage, waiting: "b")]
            ),
            CatalogPromoteGraphAlignmentProposal(
                revision: 2, rows: [row("a", handleID: "e1"), row("b", handleID: "e2")],
                connections: [connection(.files)]
            ),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.flow.bridges.map(\.id) == ["br"])
        #expect(store.lastPromoteOnlySubjectID == "a")
        #expect(model.flow.connections.first?.state == .waits(endID: "b", why: .notOnPage))
        #expect(model.flow.connectionCount == 0)
        model.mapRest()
        let proposed = await waitUntil { model.flow.connectionCount == 1 }
        #expect(proposed)
        #expect(store.lastPromoteOnlySubjectID == nil)
        #expect(model.flow.connections.first?.state == .promotes)
    }

    /// A store whose graph holds `subjects` and one relationship bridge "br" between "a" and "b".
    private func storeWithABridge(_ people: [CatalogSubject]) -> FakeStore {
        let bridge = CatalogSubject(id: "br", ref: "CPA-1", sourceID: sourceID, subjectTypeID: "type-relationship", label: "Ada and Bea", description: "")
        let store = store(subjects: people + [bridge])
        store.subjectTypesByProject[projectDir]?.append(CatalogSubjectType(
            id: "type-relationship", key: "relationship", origin: "provenencia", label: "Relationship",
            description: "", refPrefix: "REL", candidateRefPrefix: "CPA"
        ))
        func cite(_ key: String, _ subjectID: String) -> CatalogObservation {
            CatalogObservation(
                id: "obs-\(key)", ref: "OBS-\(key)", citationID: "c1", subjectID: "br", propertyID: "p-\(key)",
                polarity: "positive", valueText: "", valueInteger: nil, valueDateID: "", valueNameID: "",
                valueSubjectID: subjectID, valueTermID: "", propertyKey: key, propertyLabel: key, propertyValueType: "subject"
            )
        }
        store.observationsByGraph[graphID] = [cite("person", "a"), cite("related_to", "b")]
        return store
    }

    @Test func reproposeKeepsBridges() async {
        let store = storeWithABridge([subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")])
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e1"), row("b", handleID: "e9")]),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        let loaded = model.flow.bridges
        #expect(loaded.count == 1)
        // The graph changes under the page, then a decision proposes again: the page keeps its connections.
        store.observationsByGraph[graphID] = []
        model.session.invalidate(model.graphKey)
        let _: QueryHandle<EvidenceGraphRows> = model.session.query(model.graphKey)
        model.mapRest()
        model.setTarget(subjectID: "a", token: "handle:other")
        let proposed = await waitUntil { model.flow.rows.first { $0.subjectID == "b" }?.updated == true }
        #expect(proposed)
        #expect(model.flow.bridges == loaded)
    }

    @Test func retargetKeepsTheDecidedRowAndMarksTheSuggestionUpdated() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e1"), row("b", handleID: "e9")]),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        model.setTarget(subjectID: "a", token: "handle:other")
        let moved = await waitUntil { model.flow.rows.first { $0.subjectID == "b" }?.updated == true }
        #expect(moved)
        let ada = model.flow.rows.first { $0.subjectID == "a" }
        let bea = model.flow.rows.first { $0.subjectID == "b" }
        #expect(ada?.target.handleID == "other")
        #expect(bea?.decided == false)
    }

    @Test func promoteSendsItsGraph() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.evidenceGraphsByProject[projectDir]?.append(CatalogEvidenceGraph(
            id: "g-2", ref: "GPH-2", sourceID: sourceID, name: "Jones", description: "", artifactIDs: []
        ))
        store.subjectsByGraph["g-2"] = [subject("z", ref: "CPR-Z", label: "Zed")]
        store.subjectPositionsBySubject["z"] = CatalogSubjectPosition(subjectID: "z", gridX: 0, gridY: 0)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("z", handleID: "e1")])]
        let model = model(store: store, subjectID: "z", graphID: "g-2")
        await model.load()
        model.done()
        let promoted = await waitUntil { store.lastPromoteBatch != nil }
        #expect(promoted)
        #expect(store.recordedCalls.contains("proposePromoteGraphAlignment graph=g-2"))
        #expect(store.recordedCalls.contains("applyPromoteGraphAlignment graph=g-2 rows=1"))
        #expect((store.lastPromoteBatch ?? []).map(\.fixed.subjectID) == ["z"])
    }

    /// The Done's effects drive the reload: the canvas on screen revalidates and the sidebar recounts once.
    @Test func doneAppliesItsEffects() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        store.nextWriteEffects = CatalogWriteEffects(handles: ["h1"], evidenceGraphs: [graphID], lists: [.counts])
        let model = model(store: store, subjectID: "a")
        var recounts = 0
        model.session.onNavCountsMoved = { recounts += 1 }
        await model.load()
        model.session.apply(location: .evidenceGraph(sourceId: sourceID, graphId: graphID))
        let canvas: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(model.graphKey)
        #expect(await waitUntil { canvas?.value != nil && canvas?.isFetching == false })
        let loadsBefore = store.listSubjectsGraphIDs.count

        model.done()
        // The store records the batch before the effects apply, so wait for the Done to finish
        // (`saving` clears after `session.apply(effects)`); then the reloads it started are tracked.
        await waitForEvent { !model.flow.saving }
        await model.session.settleWrites()
        #expect(store.listSubjectsGraphIDs.count == loadsBefore + 1)
        #expect(recounts == 1)
    }

    /// The header reads its Source from the session, so a rename or a type change shows at once.
    @Test func headerFollowsSourceRow() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "t-census", title: "Census 1851", description: ""),
        ]
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(id: "t-census", key: "census", origin: "provenencia", label: "Census", description: "", iconKey: "type_census"),
            CatalogSourceType(id: "t-register", key: "register", origin: "provenencia", label: "Register", description: "", iconKey: "type_certificate"),
        ]
        let model = model(store: store, subjectID: "a")
        // Not warm: the carried title, no ref, the default mark.
        #expect(model.sourceHeader.title == "Census")
        #expect(model.sourceHeader.ref == "")
        #expect(model.sourceHeader.mark == .defaultTypeMark)

        let sources: QueryHandle<[CatalogSource]> = model.session.query(model.sourcesKey)
        let types: QueryHandle<[CatalogSourceType]> = model.session.query(model.session.sourceTypesKey)
        await waitForQuery(sources)
        await waitForQuery(types)
        #expect(model.sourceHeader.title == "Census 1851")
        #expect(model.sourceHeader.ref == "SRC-1")
        #expect(model.sourceHeader.mark == PVMarkKey(catalogKey: "type_census"))

        var renamed = CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "t-census", title: "Census 1851 (Ward 3)", description: "")
        model.session.apply(.updatedSource(renamed))
        #expect(model.sourceHeader.title == "Census 1851 (Ward 3)")

        renamed.sourceTypeID = "t-register"
        model.session.apply(.updatedSource(renamed))
        #expect(model.sourceHeader.mark == PVMarkKey(catalogKey: "type_certificate"))
        #expect(model.sourceHeader.ref == "SRC-1")
    }

    // MARK: - T-12

    @Test func donePromotesEveryRowWithATargetOnly() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e2")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        model.setTarget(subjectID: "a", token: "new")
        _ = await waitUntil { !model.isProposing }
        model.setTarget(subjectID: "b", token: "skip")
        _ = await waitUntil { !model.isProposing }
        model.done()
        // The fake records the batch before it writes the claims, so wait on the claim the test asserts.
        let promoted = await waitUntil { store.lastPromoteBatch != nil && store.claimBySubject["a"] != nil }
        #expect(promoted)
        #expect(store.lastPromoteBatch == [
            CatalogPromoteBatchRow(fixed: CatalogPromoteGraphAlignmentFixed(subjectID: "a", target: .new)),
            CatalogPromoteBatchRow(fixed: CatalogPromoteGraphAlignmentFixed(subjectID: "b", target: .skip)),
        ])
        #expect(store.claimBySubject["a"]?.status == "accepted")
        #expect(store.claimBySubject["b"] == nil)
    }

    @Test func aStaleDoneReproposes() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "", title: "Census", description: ""),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        _ = try? await store.createSubject(
            projectDir: projectDir, userID: "user-1", graphID: graphID,
            subjectTypeID: "type-person", label: "Later", description: "", placement: nil
        )
        model.done()
        let stale = await waitUntil { model.flow.staleNote != nil }
        #expect(stale)
        #expect(model.isSaving == false)
    }

    @Test func oneDecisionProposesOnce() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.setTarget(subjectID: "a", token: "handle:other")
        let settled = await waitUntil { !model.isProposing }
        #expect(settled)
        let calls = store.recordedCalls.filter { $0 == "proposePromoteGraphAlignment graph=g-1" }
        #expect(calls.count == 2)
    }

    @Test func reproposingReusesTheGraphSnapshot() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.setTarget(subjectID: "a", token: "handle:other")
        let settled = await waitUntil { !model.isProposing }
        #expect(settled)
        #expect(model.session.derivedBuildCount(.evidenceGraphContent(graphID: "g-1")) == 1)
    }

    @Test func quickDecisionsRunOneProposalAtATime() async {
        let labels = ["a", "b", "c", "d", "e", "f"]
        let subjects = labels.map { subject($0, ref: "CPR-\($0.uppercased())", label: $0) }
        let store = store(subjects: subjects)
        let allE1 = labels.map { row($0, handleID: "e1") }
        var answer1 = allE1
        answer1[5] = row("f", handleID: "f-old")
        var answer2 = allE1
        answer2[5] = row("f", handleID: "f-new")
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: allE1),
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: answer1),
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: answer2),
        ]
        let hold = store.proposePromoteGraphAlignmentHold
        let model = model(store: store, subjectID: "a", mapAll: true)
        await model.load()
        hold.isOn = true
        model.setTarget(subjectID: "a", token: "handle:other")
        await hold.untilSuspended(1)
        for id in ["b", "c", "d", "e"] {
            model.setTarget(subjectID: id, token: "handle:other")
        }
        hold.release()
        await hold.untilSuspended(1)
        #expect(model.flow.row("f")?.target.handleID == "e1")
        hold.release()
        #expect(await waitUntil { !model.isProposing })
        let calls = store.recordedCalls.filter { $0 == "proposePromoteGraphAlignment graph=g-1" }
        #expect(calls.count == 3)
        #expect(store.lastPromoteFixed.map(\.subjectID).sorted() == ["a", "b", "c", "d", "e"])
        #expect(store.lastPromoteFixed.allSatisfy { $0.handleID == "other" })
        #expect(model.flow.row("f")?.target.handleID == "f-new")
    }

    @Test func doneWaitsForAPendingProposal() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        let hold = store.proposePromoteGraphAlignmentHold
        let model = model(store: store, subjectID: "a")
        await model.load()
        hold.isOn = true
        model.setTarget(subjectID: "a", token: "handle:other")
        await hold.untilSuspended(1)
        model.setTarget(subjectID: "a", token: "handle:e1")
        #expect(model.canFinish == false)
        model.done()
        #expect(model.isSaving == false)
        hold.release()
        await hold.untilSuspended(1)
        hold.release()
        let settled = await waitUntil { model.canFinish }
        #expect(settled)
        #expect(store.lastPromoteBatch == nil)
    }

    @Test func aStaleDoneWhoseProposalFailsDropsTheStaleNote() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "", title: "Census", description: ""),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        _ = try? await store.createSubject(
            projectDir: projectDir, userID: "user-1", graphID: graphID,
            subjectTypeID: "type-person", label: "Later", description: "", placement: nil
        )
        store.proposePromoteGraphAlignmentError = CoreInvokeError.coded(status: 1, code: "promote.failed", kind: .internal, params: [])
        model.done()
        #expect(await waitUntil { model.proposeError != nil })
        #expect(model.flow.staleNote == nil)
        #expect(!model.isProposing)
    }

    @Test func mappingTheRestWhileProposingSendsTheWholePage() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "other"), row("b", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 3, rows: [row("a", handleID: "other"), row("b", handleID: "e2")]),
        ]
        let hold = store.proposePromoteGraphAlignmentHold
        let model = model(store: store, subjectID: "a")
        await model.load()
        hold.isOn = true
        model.setTarget(subjectID: "a", token: "handle:other")
        await hold.untilSuspended(1)
        model.mapRest()
        hold.isOn = false
        hold.release()
        #expect(await waitUntil { !model.isProposing })
        let calls = store.recordedCalls.filter { $0 == "proposePromoteGraphAlignment graph=g-1" }
        #expect(calls.count == 3)
        #expect(store.lastPromoteOnlySubjectID == nil)
        #expect(store.lastPromoteFixed.contains { $0.subjectID == "a" && $0.handleID == "other" })
    }

    @Test func tryAgainLoadsThePage() async {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.proposePromoteGraphAlignmentError = Boom()
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.loadError != nil)
        #expect(model.loadAttempt == 1)
        store.proposePromoteGraphAlignmentError = nil
        model.retryLoad()
        #expect(model.isLoading)
        #expect(await waitUntil { !model.isLoading })
        #expect(model.loadError == nil)
        #expect(!model.flow.rows.isEmpty)
    }

    @Test func tryAgainThatFailsAgainCountsTheAttempt() async {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.proposePromoteGraphAlignmentError = Boom()
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.loadAttempt == 1)
        let callsBefore = store.recordedCalls.filter { $0.hasPrefix("proposePromoteGraphAlignment") }.count
        model.retryLoad()
        model.retryLoad()
        #expect(await waitUntil { !model.isLoading })
        let callsAfter = store.recordedCalls.filter { $0.hasPrefix("proposePromoteGraphAlignment") }.count
        #expect(callsAfter == callsBefore + 1)
        #expect(model.loadAttempt == 2)
        #expect(model.loadError != nil)
    }

    @Test func tryAgainReadsAFailedGraphAgain() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let entry = PromoteEntry(location: .promote(
            sourceId: sourceID, graphId: graphID, subjectId: "a", kind: .person, ref: "CPR-A", title: "Ada", sourceTitle: "Census"
        ))!
        struct Boom: Error {}
        store.listSubjectsError = Boom()
        let model = PromoteModel(entry: entry, session: session, store: store, userID: "user-1")
        await model.load()
        #expect(model.loadError == L10n.string(L10n.Promote.graphUnavailable))
        store.listSubjectsError = nil
        model.retryLoad()
        #expect(await waitUntil { !model.isLoading })
        #expect(model.loadError == nil)
        #expect(!model.flow.rows.isEmpty)
    }

    @Test func tryAgainReadsAStaleGraphAgain() async {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.proposePromoteGraphAlignmentError = Boom()
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.loadError != nil)
        (model.session.queryHandle(model.graphKey) as QueryHandle<EvidenceGraphRows>?)?.markStale()
        store.proposePromoteGraphAlignmentError = nil
        model.retryLoad()
        #expect(await waitUntil { !model.isLoading })
        #expect(model.loadError == nil)
        #expect(!model.flow.rows.isEmpty)
    }

    @Test func aNewErrorBumpsTheNoticeToken() async {
        struct Boom: Error {}
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [
            CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")]),
            CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [row("a", handleID: "e9")]),
        ]
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "", title: "Census", description: ""),
        ]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        _ = await waitUntil { !model.isProposing }
        let start = model.noticeToken

        _ = try? await store.createSubject(
            projectDir: projectDir, userID: "user-1", graphID: graphID,
            subjectTypeID: "type-person", label: "Later", description: "", placement: nil
        )
        model.done()
        #expect(await waitUntil { model.flow.staleNote != nil && !model.isProposing })
        #expect(model.noticeToken == start + 1)

        store.applyPromoteGraphAlignmentError = Boom()
        model.setTarget(subjectID: "a", token: "skip")
        _ = await waitUntil { !model.isProposing }
        model.done()
        #expect(await waitUntil { model.saveError != nil && !model.isSaving })
        #expect(model.noticeToken == start + 2)

        store.applyPromoteGraphAlignmentError = nil
        store.proposePromoteGraphAlignmentError = Boom()
        model.setTarget(subjectID: "a", token: "new")
        #expect(await waitUntil { model.proposeError != nil && !model.isProposing })
        #expect(model.noticeToken == start + 3)

        let tokenAfterFirstPropose = model.noticeToken
        store.proposePromoteGraphAlignmentError = Boom()
        model.setTarget(subjectID: "a", token: "handle:other")
        #expect(await waitUntil { model.proposeError != nil && !model.isProposing })
        #expect(model.noticeToken == tokenAfterFirstPropose + 1)
    }

    @Test func newAndSkipDecisionsAreHeldOnTheNextProposal() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e2")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        model.setTarget(subjectID: "a", token: "new")
        _ = await waitUntil { !model.isProposing }
        model.setTarget(subjectID: "b", token: "skip")
        _ = await waitUntil { !model.isProposing }
        let held = store.lastPromoteFixed.sorted { $0.subjectID < $1.subjectID }
        #expect(held == [
            CatalogPromoteGraphAlignmentFixed(subjectID: "a", target: .new),
            CatalogPromoteGraphAlignmentFixed(subjectID: "b", target: .skip),
        ])
    }

    @Test func aFoundRecordIsProposedHeldAndPromoted() async {
        let store = storeWithFoundRecords([subject("a", ref: "CPR-A", label: "Ada")])
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        #expect(model.flow.row("a")?.target == .unset)

        model.hold(subjectID: "a", id: "e-far", ref: "PER-FAR", summary: nil)
        _ = await waitUntil { !model.isProposing }
        #expect(store.lastPromoteFixed == [CatalogPromoteGraphAlignmentFixed(subjectID: "a", handleID: "e-far")])
        let ada = model.flow.row("a")
        #expect(ada?.target.handleID == "e-far")

        model.done()
        let promoted = await waitUntil { store.lastPromoteBatch != nil }
        #expect(promoted)
        let batch = store.lastPromoteBatch?.first { $0.fixed.subjectID == "a" }
        #expect(batch?.fixed.target == .handle)
        #expect(batch?.fixed.handleID == "e-far")
    }

    @Test func anchorTitlesThroughTheSummary() async {
        let subjects = [
            subject("a", ref: "CPR-A", label: "Ada"),
            CatalogSubject(id: "p", ref: "CPR-P", sourceID: sourceID, subjectTypeID: "type-place", label: "Leeds", description: ""),
            subject("c", ref: "CPR-C", label: "Cy"),
        ]
        let store = store(subjects: subjects)
        store.subjectTypesByProject[projectDir]?.append(CatalogSubjectType(
            id: "type-place", key: "place", origin: "provenencia", label: "Place",
            description: "", refPrefix: "PLC", candidateRefPrefix: "CPL"
        ))
        let james = CatalogNameValue(form: "Smith, John", parts: [
            CatalogNameValuePart(value: "John", type: "given"),
            CatalogNameValuePart(value: "Smith", type: "surname"),
        ])
        let personEntity = CatalogCanonicalEntity(id: "e-a", ref: "PER-A", subjectTypeID: "type-person", label: "")
        let placeEntity = CatalogCanonicalEntity(id: "e-p", ref: "PLC-P", subjectTypeID: "type-place", label: "")
        store.membershipBySubject["a"] = CatalogSubjectMembership(
            subjectID: "a", claimID: "claim-a", entity: personEntity, kind: "person",
            summary: .person(CatalogPersonSummary(entity: personEntity, name: james, nameValueCount: 1, titleSource: .name))
        )
        store.membershipBySubject["p"] = CatalogSubjectMembership(
            subjectID: "p", claimID: "claim-p", entity: placeEntity, kind: "place",
            summary: .place(CatalogPlaceSummary(entity: placeEntity, names: ["Leeds"], titleSource: .name))
        )
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(
            revision: 1, rows: [row("a", handleID: "e1"), row("p", handleID: "e1"), row("c", handleID: "e1")]
        )]
        let model = model(store: store, subjectID: "c", mapAll: true)
        await model.load()
        #expect(model.flow.row("a")?.target == .handle(id: "e-a", ref: "PER-A", title: .name("John Smith")))
        #expect(model.flow.row("p")?.target == .handle(id: "e-p", ref: "PLC-P", title: .name("Leeds")))
    }

    private func storeWithFoundRecords(_ subjects: [CatalogSubject]) -> FakeStore {
        let store = store(subjects: subjects)
        store.membershipBySubject["x"] = CatalogSubjectMembership(
            subjectID: "x", claimID: "claim-x",
            entity: CatalogCanonicalEntity(id: "e-far", ref: "PER-FAR", subjectTypeID: "type-person", label: "Polly Jones"),
            kind: "person"
        )
        store.membershipBySubject["y"] = CatalogSubjectMembership(
            subjectID: "y", claimID: "claim-y",
            entity: CatalogCanonicalEntity(id: "p-1", ref: "PLC-1", subjectTypeID: "type-place", label: "Polly Street"),
            kind: "place"
        )
        store.seededSearchHits = [
            CatalogSearchHit.fixture(
                kind: "person", id: "e-far", ref: "PER-FAR", title: "Polly Jones", subtitle: "", matchReason: "title",
                location: WorkspaceLocation(section: .persons, entityId: "e-far")
            ),
            CatalogSearchHit.fixture(
                kind: "place", id: "p-1", ref: "PLC-1", title: "Polly Street", subtitle: "", matchReason: "title",
                location: WorkspaceLocation(section: .places, entityId: "p-1")
            ),
        ]
        return store
    }

    @Test func aRecordSearchOpensOnTheRowsKindAndDecidesNothing() async {
        let store = storeWithFoundRecords([subject("a", ref: "CPR-A", label: "Ada")])
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        let settled = await waitUntil { !model.isProposing }
        #expect(settled)
        let fixedBefore = store.lastPromoteFixed

        model.setTarget(subjectID: "a", token: PromoteFlow.Target.findToken)
        #expect(model.recordSearch?.subjectID == "a")
        #expect(model.recordSearch?.search.kinds == ["person"])
        #expect(model.flow.row("a")?.decided == false)
        #expect(model.flow.row("a")?.target == .unset)
        #expect(model.isProposing == false)
        #expect(store.lastPromoteFixed == fixedBefore)
    }

    @Test func cancellingOrMovingARecordSearchChangesNoRow() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = storeWithFoundRecords(subjects)
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        let settled = await waitUntil { !model.isProposing }
        #expect(settled)
        let rowsBefore = model.flow.rows
        let fixedBefore = store.lastPromoteFixed

        model.openRecordSearch(subjectID: "a")
        model.openRecordSearch(subjectID: "b")
        #expect(model.recordSearch?.subjectID == "b")
        model.closeRecordSearch()
        #expect(model.recordSearch == nil)
        #expect(model.flow.rows == rowsBefore)
        #expect(store.lastPromoteFixed == fixedBefore)

        model.openRecordSearch(subjectID: "a")
        model.done()
        #expect(model.recordSearch == nil)
    }

    @Test func aFoundRecordIsSearchedPickedAndHeld() async {
        let store = storeWithFoundRecords([subject("a", ref: "CPR-A", label: "Ada")])
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()

        model.openRecordSearch(subjectID: "a")
        model.recordSearchQueryChanged("Polly")
        let search = model.recordSearch!.search
        await waitForSearch(search)
        #expect(search.hits.map(\.id) == ["e-far"])

        model.pickSearchHit(id: "e-far")
        #expect(model.recordSearch == nil)
        _ = await waitUntil { !model.isProposing }
        #expect(store.lastPromoteFixed == [CatalogPromoteGraphAlignmentFixed(subjectID: "a", handleID: "e-far")])
        #expect(model.flow.row("a")?.decided == true)
        #expect(model.flow.row("a")?.target.handleID == "e-far")

        model.done()
        let promoted = await waitUntil { store.lastPromoteBatch != nil }
        #expect(promoted)
        #expect(store.lastPromoteBatch?.first { $0.fixed.subjectID == "a" }?.fixed.handleID == "e-far")
    }

    @Test func aRecordSearchShowsFailuresAndIgnoresUnknownHits() async {
        struct Boom: Error {}
        let store = storeWithFoundRecords([subject("a", ref: "CPR-A", label: "Ada")])
        store.searchCatalogError = Boom()
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        let before = model.flow.row("a")

        model.openRecordSearch(subjectID: "a")
        model.recordSearchQueryChanged("Polly")
        let search = model.recordSearch!.search
        await waitForSearch(search)
        #expect(search.line == .failed(message: search.searchError ?? ""))

        model.pickSearchHit(id: "nope")
        #expect(model.recordSearch?.subjectID == "a")
        #expect(model.flow.row("a") == before)
    }

    /// Ada and Bea on one page, each placed by the given proposal rows.
    private func loadedAdaAndBea(
        _ ada: CatalogPromoteGraphAlignmentRow,
        _ bea: CatalogPromoteGraphAlignmentRow,
        properties: [CatalogProperty] = []
    ) async -> PromoteModel {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        let store = store(subjects: subjects)
        if !properties.isEmpty { store.propertiesByProject[projectDir] = properties }
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [ada, bea])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        return model
    }

    @Test func aViaCaptionNamesTheNeighborByItsRecord() async {
        var viaA = row("b", handleID: "e2")
        viaA.viaNeighborSubjectID = "a"
        var viaZ = row("c", handleID: "e3")
        viaZ.viaNeighborSubjectID = "x"
        let subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea"), subject("c", ref: "CPR-C", label: "Cy")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), viaA, viaZ])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        let bea = model.flow.row("b")!
        let cy = model.flow.row("c")!
        #expect(model.reasonText(bea.caption!, on: bea) == L10n.Promote.viaNeighbor(neighbor: "Ada", ref: "PER-e1"))
        #expect(model.reasonText(cy.caption!, on: cy) == L10n.string(L10n.Promote.reasonVia))
        #expect(L10n.Promote.updatedDetail("x") == "Updated · x")
    }

    /// One bridge between Ada and Bea: the bridge Subject's id, its kind, the keys of its two ends, and the term it carries.
    private struct ViaBridge {
        var id: String
        var kind: EvidenceBridgeKind
        var edgeKeys: (String, String)
        var term: (property: String, key: String, origin: String, label: String)?
    }

    /// Ada and Bea on one page, joined by `bridges` (in this order), Bea's row via Ada through `via`.
    private func viaReason(bridges: [ViaBridge], via: String) async -> String {
        var subjects = [subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea")]
        for (index, bridge) in bridges.enumerated() {
            subjects.append(CatalogSubject(
                id: bridge.id, ref: "CPA-\(index + 1)", sourceID: sourceID, subjectTypeID: "type-\(bridge.kind.rawValue)",
                label: "", description: ""
            ))
        }
        let store = store(subjects: subjects)
        for kind in Set(bridges.map(\.kind)) {
            store.subjectTypesByProject[projectDir]?.append(CatalogSubjectType(
                id: "type-\(kind.rawValue)", key: kind.rawValue, origin: "provenencia", label: "Bridge",
                description: "", refPrefix: "CPA", candidateRefPrefix: "CPA"
            ))
        }
        var observations: [CatalogObservation] = []
        for bridge in bridges {
            func edge(_ key: String, _ subjectID: String) -> CatalogObservation {
                var o = CatalogObservation(
                    id: "o-\(bridge.id)-\(key)", ref: "OBS-\(bridge.id)-\(key)", citationID: "c", subjectID: bridge.id,
                    propertyID: "p-\(key)", polarity: ObservationPolarity.positive.rawValue, valueText: "",
                    valueInteger: nil, valueDateID: "", valueNameID: "", valueSubjectID: subjectID, valueTermID: "",
                    propertyKey: key, propertyLabel: key, propertyValueType: PropertyValueType.subject.rawValue
                )
                o.valueSubjectID = subjectID
                return o
            }
            observations += [edge(bridge.edgeKeys.0, "a"), edge(bridge.edgeKeys.1, "b")]
            if let term = bridge.term {
                var o = edge(term.property, "")
                o.id = "o-\(bridge.id)-term"
                o.valueText = term.label
                o.valueTermID = "term-1"
                o.valueTermKey = term.key
                o.valueTermOrigin = term.origin
                o.propertyValueType = PropertyValueType.term.rawValue
                observations.append(o)
            }
        }
        store.observationsByGraph[graphID] = observations
        var viaA = row("b", handleID: "e2")
        viaA.viaNeighborSubjectID = "a"
        viaA.viaBridgeSubjectID = via
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), viaA])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        let bea = model.flow.row("b")!
        return model.reasonText(bea.caption!, on: bea)
    }

    /// Ada and Bea on one page, joined by one bridge of `kind` that carries `term`.
    private func viaReason(
        kind: EvidenceBridgeKind,
        edgeKeys: (String, String),
        term: (property: String, key: String, origin: String, label: String)?
    ) async -> String {
        await viaReason(bridges: [ViaBridge(id: "br", kind: kind, edgeKeys: edgeKeys, term: term)], via: "br")
    }

    /// Ada and Bea on one page, joined by a witness bridge listed first and a subject bridge; Bea's row via
    /// Ada through `viaBridge`.
    private func viaReasonOfTwoBridges(viaBridge: String) async -> String {
        let provenencia = CatalogOrigin.provenencia
        return await viaReason(bridges: [
            ViaBridge(id: "br-witness", kind: .participation, edgeKeys: ("person", "event"), term: ("role", "witness", provenencia, "Witness")),
            ViaBridge(id: "br-subject", kind: .participation, edgeKeys: ("person", "event"), term: ("role", "subject", provenencia, "Subject")),
        ], via: viaBridge)
    }

    @Test func aViaReasonNamesTheBridgeItCameThrough() async {
        #expect(await viaReasonOfTwoBridges(viaBridge: "br-subject") == L10n.Promote.via(neighbor: "Ada", ref: "PER-e1", role: "subject"))
        #expect(await viaReasonOfTwoBridges(viaBridge: "") == L10n.Promote.viaNeighbor(neighbor: "Ada", ref: "PER-e1"))
    }

    @Test func aViaReasonNamesTheTermInLowercase() async {
        let provenencia = CatalogOrigin.provenencia
        #expect(await viaReason(
            kind: .participation, edgeKeys: ("person", "event"),
            term: ("role", "subject", provenencia, "Subject")
        ) == L10n.Promote.via(neighbor: "Ada", ref: "PER-e1", role: "subject"))
        #expect(await viaReason(
            kind: .relationship, edgeKeys: ("person", "related_to"),
            term: ("relationship_type", "spouse", provenencia, "Spouse")
        ) == L10n.Promote.via(neighbor: "Ada", ref: "PER-e1", role: "spouse"))
        #expect(await viaReason(
            kind: .placeRelationship, edgeKeys: ("from", "to"),
            term: ("place_relationship_type", "part_of", provenencia, "Part of")
        ) == L10n.Promote.via(neighbor: "Ada", ref: "PER-e1", role: "part of"))
        // A location has no term, so the reason names only the neighbor.
        #expect(await viaReason(
            kind: .location, edgeKeys: ("event", "place"), term: nil
        ) == L10n.Promote.viaNeighbor(neighbor: "Ada", ref: "PER-e1"))
        // A researcher's term keeps its own label, lowercased.
        #expect(await viaReason(
            kind: .participation, edgeKeys: ("person", "event"),
            term: ("role", "godparent", "user", "Godparent")
        ) == L10n.Promote.via(neighbor: "Ada", ref: "PER-e1", role: "godparent"))
    }

    @Test func movesAreWordedNamingTheNeighbor() async {
        let model = await loadedAdaAndBea(row("a", handleID: "e1"), row("b", handleID: "e2"))
        let bea = model.flow.row("b")!
        #expect(model.reasonText(.neighborPlaced(neighborID: "a"), on: bea) == L10n.Promote.neighborPlaced(neighbor: "Ada", ref: "PER-e1"))
        #expect(model.reasonText(.neighborMoved(neighborID: "a"), on: bea) == L10n.Promote.neighborMoved(neighbor: "Ada", ref: "PER-e1"))
        #expect(model.reasonText(.neighborReleased(neighborID: "a"), on: bea) == L10n.Promote.neighborReleased(neighbor: "Ada"))
        #expect(model.reasonText(.neighborMoved(neighborID: "zz"), on: bea) == L10n.string(L10n.Promote.reasonMoveUnknown))
        // A neighbor with no record to name is not named by its Source ref.
        model.setTarget(subjectID: "a", token: "skip")
        _ = await waitUntil { !model.isProposing }
        let unknown = L10n.string(L10n.Promote.reasonMoveUnknown)
        #expect(model.reasonText(.neighborPlaced(neighborID: "a"), on: bea) == unknown)
        #expect(model.reasonText(.neighborMoved(neighborID: "a"), on: bea) == unknown)
        #expect(model.reasonText(.neighborReleased(neighborID: "a"), on: bea) == L10n.Promote.neighborReleased(neighbor: "Ada"))
    }

    @Test func aPlacedEventsRowCarriesItsDate() async {
        let wedding = CatalogSubject(
            id: "m", ref: "CPR-M", sourceID: sourceID, subjectTypeID: "type-event", label: "Wedding", description: ""
        )
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada"), wedding])
        store.subjectTypesByProject[projectDir]?.append(CatalogSubjectType(
            id: "type-event", key: "event", origin: "provenencia", label: "Event",
            description: "", refPrefix: "EVT", candidateRefPrefix: "CEV"
        ))
        let married = CatalogDateValueInput(kind: "point", startYear: 1842, startMonth: 5, startDay: 12)
        store.eventTitlesByGraph[graphID] = [
            "m": CatalogSourceEventTitle(
                title: CatalogEventTitle(rule: .label, label: "Wedding", ref: "CPR-M"),
                dating: CatalogDating(kind: .occurrence, low: married)
            ),
        ]
        var eventRow = row("m", handleID: "e2")
        eventRow.kind = "event"
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1"), eventRow])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        #expect(model.flow.row("m")?.date == DateRowDisplay.line(date: married, includesPhrase: false))
        #expect(model.flow.row("m")?.date.isEmpty == false)
        #expect(model.flow.row("a")?.date == "")
    }

    /// T-8 (D-10, AC-1.1).
    @Test func unsavedEntryAfterAManualChange() async {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        let entry = model.unsavedEntries[0]
        #expect(entry.state() == nil)
        model.setTarget(subjectID: "a", token: "handle:other")
        #expect(entry.state() == .dirty)
        #expect(entry.label() == "1 Promote decision")

        // Rows loaded again without the decided one leave nothing to lose.
        await model.load()
        #expect(entry.state() == nil)

        model.setTarget(subjectID: "a", token: "handle:other")
        entry.discard()
        #expect(entry.state() == nil)
    }

    /// A row that left the proposal is no unsaved entry of either kind.
    @Test func aRowThatLeftTheProposalIsNoUnsavedEntry() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.setTarget(subjectID: "a", token: "handle:other")
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 2, rows: [])]
        await model.load()
        #expect(model.unsavedEntries.allSatisfy { $0.state() == nil })
    }

    /// T-7 (D-7, AC-1.6, AC-1.7): a typed research label is unsaved work that decides nothing and
    /// proposes nothing; a blank one is not.
    @Test func aTypedLabelIsUnsavedWork() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        var suggested = row("a", handleID: "e1")
        suggested.titledByRefHandleIDs = ["e1"]
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [suggested])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        let entry = model.unsavedEntries[1]
        let proposals = store.recordedCalls.filter { $0.hasPrefix("proposePromoteGraphAlignment") }.count
        #expect(model.flow.row("a")?.offersLabel == true)
        #expect(entry.state() == nil)

        model.setLabel(subjectID: "a", text: "   ")
        #expect(entry.state() == nil)
        model.setLabel(subjectID: "a", text: "Mother of James")
        #expect(entry.state() == .dirty)
        #expect(entry.label() == "1 research label")
        #expect(model.flow.row("a")?.decided == false)
        #expect(!model.isProposing)
        #expect(store.recordedCalls.filter { $0.hasPrefix("proposePromoteGraphAlignment") }.count == proposals)
    }

    /// T-9 (D-8, AC-2.5, AC-2.6): the page's unsaved work is two entries, decisions and research labels,
    /// each dirty on its own, and Discard clears both.
    @Test func unsavedEntriesNameDecisionsAndLabelsApart() async {
        let store = store(subjects: [
            subject("a", ref: "CPR-A", label: "Ada"), subject("b", ref: "CPR-B", label: "Bea"), subject("c", ref: "CPR-C", label: "Cy"),
        ])
        var third = row("c", handleID: "e3")
        third.titledByRefHandleIDs = ["e3"]
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(
            revision: 1, rows: [row("a", handleID: "e1"), row("b", handleID: "e2"), third]
        )]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.mapRest()
        _ = await waitUntil { model.flow.mappedRest && !model.isProposing }
        func dirtyLabels() -> [String] { model.unsavedEntries.filter { $0.state() == .dirty }.map { $0.label() } }
        #expect(dirtyLabels().isEmpty)

        model.setLabel(subjectID: "c", text: "Mother of James")
        #expect(dirtyLabels() == ["1 research label"])

        model.setTarget(subjectID: "a", token: "handle:other")
        _ = await waitUntil { !model.isProposing }
        model.setTarget(subjectID: "b", token: "handle:other")
        _ = await waitUntil { !model.isProposing }
        #expect(dirtyLabels() == ["2 Promote decisions", "1 research label"])

        model.unsavedEntries[0].discard()
        #expect(dirtyLabels().isEmpty)
    }

    /// T-7 (D-5, AC-1.2): Done sends the label as typed.
    @Test func doneSendsTheLabel() async {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        var nameless = row("a", handleID: "e1")
        nameless.newTitledByRef = true
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [nameless])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        model.setTarget(subjectID: "a", token: "new")
        _ = await waitUntil { !model.isProposing }
        model.setLabel(subjectID: "a", text: " the Smith household ")
        model.done()
        #expect(await waitUntil { store.lastPromoteBatch != nil })
        #expect(store.lastPromoteBatch == [
            CatalogPromoteBatchRow(
                fixed: CatalogPromoteGraphAlignmentFixed(subjectID: "a", target: .new),
                label: " the Smith household "
            ),
        ])
    }

    /// A model on an attached navigation at its Promote place, its entry on the window's list and
    /// one decision made, so Done has something to save.
    private func promotePage(
        store: FakeStore, uuid: String
    ) async throws -> (model: PromoteModel, navigation: WorkspaceNavigation) {
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        await model.load()
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: uuid)
        model.navigation = navigation
        navigation.go(to: model.entry.location)
        navigation.leaveCheck.work.add(.asked(model.unsavedEntries[0]))
        model.setTarget(subjectID: "a", token: "handle:other")
        #expect(model.unsavedEntries[0].state() == .dirty)
        #expect(await waitUntil { model.canFinish })
        return (model, navigation)
    }

    /// T-7 (AC-1.1, D-7): a leave asked during Done waits, then goes where it was asked.
    @Test func aLeaveDuringDoneWaitsAndGoesWhereAsked() async throws {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        let (model, navigation) = try await promotePage(store: store, uuid: "00000000-0000-7000-8000-0000000000c1")

        store.applyPromoteGraphAlignmentHold.isOn = true
        model.done()
        await store.applyPromoteGraphAlignmentHold.untilSuspended(1)
        #expect(model.unsavedEntries[0].state() == .saving)
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.leaveCheck.isHolding)
        #expect(navigation.leaveCheck.ask == nil)
        #expect(navigation.currentLocation == model.entry.location)

        store.applyPromoteGraphAlignmentHold.release()
        #expect(await waitUntil { navigation.currentLocation == .sectionRoot(.metadata) })
        #expect(navigation.currentLocation != model.entry.graphLocation)
        #expect(!navigation.leaveCheck.isHolding)
        #expect(model.session.toasts.entries.count == 1)
    }

    /// T-8 (AC-1.2, AC-1.3, D-6): a failed or stale Done cancels the leave.
    @Test func aFailedDoneCancelsTheLeave() async throws {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        let (model, navigation) = try await promotePage(store: store, uuid: "00000000-0000-7000-8000-0000000000c2")

        store.applyPromoteGraphAlignmentError = Boom()
        store.applyPromoteGraphAlignmentHold.isOn = true
        model.done()
        await store.applyPromoteGraphAlignmentHold.untilSuspended(1)
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.leaveCheck.isHolding)
        store.applyPromoteGraphAlignmentHold.release()
        #expect(await waitUntil { !navigation.leaveCheck.isHolding })
        #expect(model.saveError != nil)
        #expect(navigation.currentLocation == model.entry.location)

        // A stale refusal: the graph gained a Subject since the proposal.
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: sourceID, ref: "SRC-1", sourceTypeID: "", title: "Census", description: ""),
        ]
        store.applyPromoteGraphAlignmentError = nil
        store.applyPromoteGraphAlignmentHold.isOn = false
        _ = try? await store.createSubject(
            projectDir: projectDir, userID: "user-1", graphID: graphID,
            subjectTypeID: "type-person", label: "Later", description: "", placement: nil
        )
        #expect(await waitUntil { model.canFinish })
        store.applyPromoteGraphAlignmentHold.isOn = true
        model.done()
        await store.applyPromoteGraphAlignmentHold.untilSuspended(1)
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.leaveCheck.isHolding)
        store.applyPromoteGraphAlignmentHold.release()
        #expect(await waitUntil { model.flow.staleNote != nil && !navigation.leaveCheck.isHolding })
        #expect(navigation.currentLocation == model.entry.location)
    }

    /// T-10 (AC-1.8, D-7): with no leave held, Done goes to the graph.
    @Test func doneGoesToTheGraph() async throws {
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        let (model, navigation) = try await promotePage(store: store, uuid: "00000000-0000-7000-8000-0000000000c3")
        model.done()
        #expect(await waitUntil { navigation.currentLocation == model.entry.graphLocation })
    }

    /// T-11 (AC-2.1, AC-2.2, D-8).
    @Test func doneIsOffUntilTheFirstLoad() async {
        struct Boom: Error {}
        let store = store(subjects: [subject("a", ref: "CPR-A", label: "Ada")])
        store.promoteProposals = [CatalogPromoteGraphAlignmentProposal(revision: 1, rows: [row("a", handleID: "e1")])]
        let model = model(store: store, subjectID: "a")
        #expect(!model.canFinish)
        model.done()
        #expect(store.lastPromoteBatch == nil)
        #expect(!model.isSaving)

        store.proposePromoteGraphAlignmentError = Boom()
        await model.load()
        #expect(!model.canFinish)

        store.proposePromoteGraphAlignmentError = nil
        await model.load()
        #expect(model.canFinish)
    }

    /// T-8 (D-10, AC-1.6).
    @Test func cancelAsksThenGoesToTheGraph() async throws {
        let subjects = [subject("a", ref: "CPR-A", label: "Ada")]
        let store = store(subjects: subjects)
        let (model, navigation) = try await promotePage(store: store, uuid: "00000000-0000-7000-8000-0000000000bb")

        model.leave()
        #expect(navigation.leaveCheck.isHolding)
        #expect(navigation.leaveCheck.ask?.labels == ["1 Promote decision"])
        #expect(navigation.currentLocation != model.entry.graphLocation)

        navigation.leaveCheck.discard()
        #expect(navigation.currentLocation == model.entry.graphLocation)
        #expect(model.unsavedEntries[0].state() == nil)
    }
}
