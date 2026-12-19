import Foundation
import os
import Testing
@testable import Provenencia

/// Counts loader calls. Loaders run off the main actor and can overlap, so the
/// count is guarded by a lock.
private final class Counter: Sendable {
    private let value = OSAllocatedUnfairLock(initialState: 0)

    var count: Int { value.withLock { $0 } }

    func increment() { value.withLock { $0 += 1 } }
}

@Suite(.serialized)
@MainActor
struct WorkspaceSessionTests {
    private let projectDir = "/tmp/workspace-session.provenencia"

    private func makeSession(store: FakeStore = FakeStore()) -> WorkspaceSession {
        WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
    }

    /// D-10, AC-2.2 – AC-2.5: a history move to the Sources list puts its open Source back; a push, and a
    /// history move to any other place, leave the session alone.
    struct HistoryStateCase: CustomTestStringConvertible, Sendable {
        let name: String
        let location: WorkspaceLocation
        let kind: WorkspaceArrivalKind
        let expected: String?
        var testDescription: String { name }
    }

    @Test(arguments: [
        HistoryStateCase(
            name: "history, Sources list left with s2 open",
            location: WorkspaceLocation(section: .sources, revisit: WorkspaceRevisit(openSourceId: "s2")),
            kind: .history, expected: "s2"
        ),
        HistoryStateCase(
            name: "history, Sources list left with none open",
            location: .sectionRoot(.sources), kind: .history, expected: nil
        ),
        HistoryStateCase(
            name: "push, Sources list left with s2 open",
            location: WorkspaceLocation(section: .sources, revisit: WorkspaceRevisit(openSourceId: "s2")),
            kind: .push, expected: "s1"
        ),
        HistoryStateCase(
            name: "history, a Source page",
            location: .sourcePage(sourceId: "s9"), kind: .history, expected: "s1"
        ),
    ])
    func historyReopensTheSourceAListEntryHad(_ c: HistoryStateCase) {
        let session = makeSession()
        session.setOpenSource("s1")
        session.applyHistoryState(c.location, kind: c.kind)
        #expect(session.openSourceID == c.expected)
    }

    @Test func evidenceGraphIndexFollowsTheListRevision() {
        let session = makeSession()
        let key = session.evidenceGraphsKey
        #expect(session.evidenceGraphs(sourceID: "s1") == nil)
        #expect(session.evidenceGraphsBySource.isEmpty)

        session.setQueryValue(key, value: [
            evidenceGraph("g1", sourceID: "s1", name: "Default"),
            evidenceGraph("g2", sourceID: "s2", name: "Default"),
            evidenceGraph("g3", sourceID: "s1", name: "Jones"),
        ])
        #expect(session.evidenceGraph(id: "g3")?.name == "Jones")
        #expect(session.evidenceGraphs(sourceID: "s1")?.map(\.id) == ["g1", "g3"])
        #expect(session.evidenceGraphs(sourceID: "s2")?.map(\.id) == ["g2"])
        #expect(session.evidenceGraphs(sourceID: "s9")?.isEmpty == true)
        #expect(session.evidenceGraphsBySource.keys.sorted() == ["s1", "s2"])

        session.setQueryValue(key, value: [
            evidenceGraph("g1", sourceID: "s1", name: "Default"),
        ])
        #expect(session.evidenceGraph(id: "g3") == nil)
        #expect(session.evidenceGraphs(sourceID: "s1")?.map(\.id) == ["g1"])
        #expect(session.evidenceGraphsBySource.keys.sorted() == ["s1"])
    }

    /// T-6 (D-5, AC-1.7): a type is gone only once a settled list lacks it.
    @Test func sourceTypePresenceWaitsForASettledList() {
        let session = makeSession()
        let census = CatalogSourceType(id: "typ-1", key: "census", origin: "user", label: "Census", description: "")
        let book = CatalogSourceType(id: "typ-2", key: "book", origin: "user", label: "Book", description: "")
        if case .unknown = session.sourceTypePresence(id: "typ-1") {} else {
            Issue.record("expected .unknown before the list is warmed")
        }
        session.setQueryValue(session.sourceTypesKey, value: [census, book])
        if case .present(let row) = session.sourceTypePresence(id: "typ-1") {
            #expect(row == census)
        } else {
            Issue.record("expected .present")
        }
        session.setQueryValue(session.sourceTypesKey, value: [book])
        if case .gone = session.sourceTypePresence(id: "typ-1") {} else {
            Issue.record("expected .gone once the settled list lacks the type")
        }
        #expect(session.sourceType(id: "typ-1") == nil)
        #expect(session.sourceType(id: "typ-2") == book)
        session.sourceTypesHandle?.markStale()
        if case .unknown = session.sourceTypePresence(id: "typ-1") {} else {
            Issue.record("expected .unknown while the list is stale")
        }
    }

    @Test func evidenceGraphSnapshotReadsTheThreeKeys() async throws {
        let store = FakeStore()
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: "t-person", key: "person", origin: "provenencia", label: "Person", description: "",
                refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        store.subjectsByGraph["g1"] = [
            CatalogSubject(id: "s1", ref: "CPR-1", sourceID: "src", subjectTypeID: "t-person", label: "Ada", description: ""),
        ]
        for (index, id) in ["s1", "s2"].enumerated() {
            store.subjectPositionsBySubject[id] = CatalogSubjectPosition(subjectID: id, gridX: Int64(index * 3), gridY: 0)
        }
        let session = makeSession(store: store)

        let snapshot = try #require(await session.evidenceGraphContent(graphID: "g1"))
        #expect(snapshot.subjects.map(\.id) == ["s1"])
        // Asked again with no write between, the one snapshot is returned.
        _ = try #require(await session.evidenceGraphContent(graphID: "g1"))
        #expect(session.derivedBuildCount(.evidenceGraphContent(graphID: "g1")) == 1)

        // A stale graph key is read again.
        store.subjectsByGraph["g1"] = [
            CatalogSubject(id: "s1", ref: "CPR-1", sourceID: "src", subjectTypeID: "t-person", label: "Ada", description: ""),
            CatalogSubject(id: "s2", ref: "CPR-2", sourceID: "src", subjectTypeID: "t-person", label: "Bea", description: ""),
        ]
        let graphKey = CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: "g1")
        (session.queryHandle(graphKey) as QueryHandle<EvidenceGraphRows>?)?.markStale()
        let reloaded = try #require(await session.evidenceGraphContent(graphID: "g1"))
        #expect(Set(reloaded.subjects.map(\.id)) == ["s1", "s2"])
        #expect(session.derivedBuildCount(.evidenceGraphContent(graphID: "g1")) == 2)

        // Rows that cannot be read give nothing.
        struct Boom: Error {}
        let failing = FakeStore()
        failing.listSubjectsError = Boom()
        #expect(await makeSession(store: failing).evidenceGraphContent(graphID: "g1") == nil)
    }

    /// T-12 (D-15, AC-4.1): the placed snapshot holds the content's cards the positions key holds, each at
    /// the key's cell, and no card the key lacks.
    @Test func placedSnapshotKeepsOnlyCardsTheKeyHolds() {
        let session = makeSession()
        let project = session.projectKey
        func person(_ id: String) -> CatalogSubject {
            CatalogSubject(id: id, ref: "CPR-\(id)", sourceID: "src", subjectTypeID: "t-person", label: id, description: "")
        }
        var fields = PropertiesSnapshot.empty
        fields.types = [
            CatalogSubjectType(
                id: "t-person", key: "person", origin: "provenencia", label: "Person", description: "",
                refPrefix: "PER", candidateRefPrefix: "CPR"
            ),
        ]
        session.setQueryValue(.propertiesWorkspace(project: project), value: fields)
        seedEvidenceGraph(
            session,
            graphID: "g1",
            rows: EvidenceGraphRows(graphId: "g1", subjects: [person("s1"), person("s2")]),
            cells: ["s1": CatalogGridCell(gridX: 5, gridY: 5), "gone": CatalogGridCell(gridX: 9, gridY: 9)]
        )
        let placed = session.placedEvidenceGraphSnapshot(graphID: "g1")
        #expect(session.evidenceGraphContent(graphID: "g1").subjects.map(\.id) == ["s1", "s2"])
        #expect(placed.subjects.map(\.id) == ["s1"])
        #expect(placed.subjects.first.map { [$0.gridX, $0.gridY] } == [5, 5])
        #expect(placed.bridges.isEmpty)
    }

    /// T-14 (D-16, AC-4.2): a graph is read once every key holds a value or has failed.
    @Test func graphIsReadOnceEveryKeyAnswers() async {
        let session = makeSession()
        let project = session.projectKey
        let keys = EvidenceGraphSnapshotKeys(project: project, graphId: "g1")
        #expect(session.evidenceGraphIsRead(graphID: "g1") == false)
        session.setQueryValue(keys.rows, value: EvidenceGraphRows(graphId: "g1"))
        session.setQueryValue(keys.properties, value: PropertiesSnapshot.empty)
        session.setQueryValue(keys.rules, value: [CatalogConnectRule]())
        #expect(session.evidenceGraphIsRead(graphID: "g1") == false)
        session.setQueryValue(keys.positions, value: [String: CatalogGridCell]())
        #expect(session.evidenceGraphIsRead(graphID: "g1"))

        // A failed read answers too.
        struct Failure: Error {}
        let failing = FakeStore()
        failing.listSubjectPositionsError = Failure()
        let failed = makeSession(store: failing)
        let failedKeys = EvidenceGraphSnapshotKeys(project: failed.projectKey, graphId: "g1")
        failed.setQueryValue(failedKeys.rows, value: EvidenceGraphRows(graphId: "g1"))
        failed.setQueryValue(failedKeys.properties, value: PropertiesSnapshot.empty)
        failed.setQueryValue(failedKeys.rules, value: [CatalogConnectRule]())
        let _: QueryHandle<[String: CatalogGridCell]> = failed.query(failedKeys.positions)
        _ = await failed.readyValue(failedKeys.positions) as [String: CatalogGridCell]?
        #expect(failed.evidenceGraphIsRead(graphID: "g1"))

        // A retry of the failed read answers still: the held error keeps the graph read.
        failing.listSubjectPositionsError = nil
        failing.listSubjectPositionsHold.isOn = true
        let _: QueryHandle<[String: CatalogGridCell]> = failed.reread(failedKeys.positions)
        await failing.listSubjectPositionsHold.untilSuspended(1)
        #expect(failed.evidenceGraphIsRead(graphID: "g1"))
        failing.listSubjectPositionsHold.isOn = false
        failing.listSubjectPositionsHold.release()
    }

    /// T-6 (AC-2.3, AC-2.4, D-7): a deleted graph takes its hidden keys and what is built from them; a
    /// graph on screen keeps its keys.
    @Test func graphDeleteEvictsItsHiddenKeys() {
        let session = makeSession()
        let project = session.projectKey
        func keys(_ id: String) -> [CatalogQueryKey] {
            [
                .evidenceGraph(project: project, graphId: id),
                .evidenceGraphPositions(project: project, graphId: id),
                .citationCounts(project: project, graphId: id),
            ]
        }
        func warm() {
            for id in ["g1", "g2"] {
                session.setQueryValue(.evidenceGraph(project: project, graphId: id), value: EvidenceGraphRows(graphId: id))
                session.setQueryValue(.evidenceGraphPositions(project: project, graphId: id), value: [String: CatalogGridCell]())
                session.setQueryValue(.citationCounts(project: project, graphId: id), value: [String: Int]())
            }
            _ = session.placedEvidenceGraphSnapshot(graphID: "g1")
            _ = session.derived(
                .evidenceGraphText(graphID: "g1"),
                inputs: [.derived(.evidenceGraphContent(graphID: "g1"))]
            ) {
                session.evidenceGraphContent(graphID: "g1")
            }
        }
        func isWarm(_ key: CatalogQueryKey) -> Bool {
            switch key.kind {
            case .fixed(.citationCounts): (session.queryHandle(key) as QueryHandle<[String: Int]>?) != nil
            case .fixed(.evidenceGraphPositions): (session.queryHandle(key) as QueryHandle<[String: CatalogGridCell]>?) != nil
            default: (session.queryHandle(key) as QueryHandle<EvidenceGraphRows>?) != nil
            }
        }
        warm()
        #expect(session.derivedEntries[.placedEvidenceGraphSnapshot(graphID: "g1")] != nil)
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .evidenceGraph, ids: ["g1"])]))
        #expect(keys("g1").allSatisfy { !isWarm($0) })
        #expect(keys("g2").allSatisfy { isWarm($0) })
        for id: DerivedValueID in [
            .evidenceGraphContent(graphID: "g1"), .placedEvidenceGraphSnapshot(graphID: "g1"), .evidenceGraphText(graphID: "g1"),
        ] {
            #expect(session.derivedEntries[id] == nil)
        }

        // A graph on screen keeps its keys: its page reads gone on reload.
        warm()
        session.apply(location: WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g1", sourceSurface: .graph))
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .evidenceGraph, ids: ["g1"])]))
        #expect(keys("g1").allSatisfy { isWarm($0) })
    }

    @Test func evidenceGraphsReadFollowsTheHandle() async {
        struct TestFailure: Error {}
        let session = makeSession()
        func isLoading(_ read: QueryRead<[CatalogEvidenceGraph]>) -> Bool { read.isLoading }

        // No handle yet.
        #expect(isLoading(session.evidenceGraphsRead(sourceID: "s1")))

        // A handle that has not loaded yet.
        let pending: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        #expect(isLoading(session.evidenceGraphsRead(sourceID: "s1")))
        await waitForQuery(pending)

        // A failure with no value.
        let failedSession = makeSession()
        let failing = failedSession.ensureQuery(failedSession.evidenceGraphsKey) { () async throws -> [CatalogEvidenceGraph] in
            throw TestFailure()
        }
        await waitForQuery(failing)
        guard case .failed(let error) = failedSession.evidenceGraphsRead(sourceID: "s1") else {
            Issue.record("expected .failed")
            return
        }
        #expect(error is TestFailure)

        // Loaded: the Source's graphs, or loading when the list has none for it.
        let loadedSession = makeSession()
        loadedSession.setQueryValue(loadedSession.evidenceGraphsKey, value: [
            evidenceGraph("g1", sourceID: "s1", name: "Default"),
            evidenceGraph("g3", sourceID: "s1", name: "Jones"),
        ])
        guard case .loaded(let graphs) = loadedSession.evidenceGraphsRead(sourceID: "s1") else {
            Issue.record("expected .loaded")
            return
        }
        #expect(graphs.map(\.id) == ["g1", "g3"])
        #expect(isLoading(loadedSession.evidenceGraphsRead(sourceID: "s9")))
    }

    @Test func artifactIDsInNoGraphReadsTheIndex() {
        let session = makeSession()
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: ["a1"]) == nil)

        session.setQueryValue(session.evidenceGraphsKey, value: [
            evidenceGraph("g1", sourceID: "s1", name: "Default", artifactIDs: ["a1"]),
            evidenceGraph("g3", sourceID: "s1", name: "Jones", artifactIDs: ["a1", "a2"]),
            evidenceGraph("g2", sourceID: "s2", name: "Default", artifactIDs: ["a3"]),
        ])
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: ["a1", "a2", "a3"]) == ["a3"])
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: []) == [])
        // A list with no graph for the Source is a list not yet refreshed.
        #expect(session.artifactIDsInNoGraph(sourceID: "s9", artifactIDs: ["a1"]) == nil)
    }

    @Test func artifactIDsInNoGraphIsNilWhileTheListRefetches() async {
        let session = makeSession()
        let rows = [evidenceGraph("g1", sourceID: "s1", name: "Default", artifactIDs: ["a1"])]
        session.setQueryValue(session.evidenceGraphsKey, value: rows)
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: ["a1", "a2"]) == ["a2"])

        // A refetch of the loaded list: the old value stays readable, but it
        // may lack a link just saved, so nothing is marked until it settles.
        let hold = FakeHold()
        hold.isOn = true
        session.invalidate(session.evidenceGraphsKey)
        let handle = session.ensureQuery(session.evidenceGraphsKey) { () async throws -> [CatalogEvidenceGraph] in
            await hold.wait()
            return [evidenceGraph("g1", sourceID: "s1", name: "Default", artifactIDs: ["a1", "a2"])]
        }
        #expect(handle.isFetching)
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: ["a1", "a2"]) == nil)

        await hold.untilSuspended(1)
        hold.release()
        await waitForQuery(handle)
        #expect(session.artifactIDsInNoGraph(sourceID: "s1", artifactIDs: ["a1", "a2"]) == [])
    }

    // MARK: close

    private func closeKey(_ session: WorkspaceSession) -> CatalogQueryKey {
        CatalogQueryKey.metadataFieldsList(project: session.projectKey)
    }

    /// AC-1.6, D-6: a write that saved while its call failed reloads the visible key, marks the hidden
    /// one stale, adds one info toast and throws `CatalogSavedWithoutRow`; with no effects it does the same.
    @Test(arguments: [CatalogWriteEffects.empty, CatalogWriteEffects(handles: ["h-1"], activity: CatalogActivity(revision: 9, at: "2026-12-10T00:00:00Z"))])
    func aSaveWhoseRowWasNotReadReloadsAndToasts(effects: CatalogWriteEffects) async throws {
        let store = FakeStore()
        let session = makeSession(store: store)
        let sources: QueryHandle<[CatalogSource]> = session.query(.sourcesList(project: session.projectKey))
        await waitForQuery(sources)
        session.apply(location: .sectionRoot(.persons))
        let persons: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .person))
        await waitForQuery(persons)
        let sourceReads = store.listSourcesCalls
        let personReads = listCalls(store, .person).count

        var thrown: (any Error)?
        do {
            try await session.saving { throw CoreInvokeError.savedNotRead(effects: effects) }
        } catch {
            thrown = error
        }
        #expect(thrown is CatalogSavedWithoutRow)

        // The hidden Sources list is marked stale and not loaded; the visible Persons list reloads.
        #expect(sources.isStale)
        #expect(store.listSourcesCalls == sourceReads)
        await waitForQuery(persons)
        #expect(listCalls(store, .person).count == personReads + 1)
        #expect(session.toasts.entries.count == 1)
        #expect(session.toasts.entries.first?.tone == .info)
        #expect(session.toasts.entries.first?.title == L10n.string(L10n.Workspace.savedNotReadTitle))
    }

    /// F-1: a counted write that lost its reply recounts the sidebar once, as `apply` does.
    @Test func aSaveWhoseRowWasNotReadRecountsTheSidebar() async throws {
        let session = makeSession()
        var recounts = 0
        session.onNavCountsMoved = { recounts += 1 }
        do {
            try await session.saving { throw CoreInvokeError.savedNotRead(effects: CatalogWriteEffects(lists: [.counts])) }
        } catch {}
        await session.settleWrites()
        #expect(recounts == 1)
    }

    /// AC-1.7: a value is returned and any other error is rethrown, each with no toast.
    @Test func savingPassesOtherOutcomesThrough() async throws {
        let session = makeSession()
        let value = try await session.saving { 42 }
        #expect(value == 42)

        let coded = CoreInvokeError.coded(status: 1, code: "sources.not_found", kind: .notFound, params: [])
        var thrown: (any Error)?
        do {
            try await session.saving { throw coded }
        } catch {
            thrown = error
        }
        #expect(thrown as? CoreInvokeError == coded)
        #expect(session.toasts.entries.isEmpty)
    }

    @Test func closeBeforeALoadStartsCallsNoStore() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = closeKey(session)
        let _: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await session.close()
        #expect(store.script.calls(CoreMethod.listMetadataFields).isEmpty)
    }

    @Test func closeWaitsForALoadInFlightAndDropsIt() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = closeKey(session)
        let hold = store.script.hold(CoreMethod.listMetadataFields)
        hold.isOn = true
        let handle: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await hold.untilSuspended(1)
        let closing = Task { await session.close() }
        for _ in 0 ..< 20 { await Task.yield() }
        #expect(store.script.calls(CoreMethod.closeCatalogSession).isEmpty)
        hold.release()
        await closing.value
        #expect(handle.value == nil)
        #expect(store.script.calls(CoreMethod.closeCatalogSession).count == 1)
    }

    @Test func closedSessionStartsNoLoadOrRecount() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = closeKey(session)
        var recounts = 0
        session.onNavCountsMoved = { recounts += 1 }
        let _: QueryHandle<[CatalogMetadataField]> = session.query(key)
        await session.settleWrites()
        await session.close()
        let baseline = store.script.calls(CoreMethod.listMetadataFields).count
        let _: QueryHandle<[CatalogMetadataField]> = session.reread(key)
        let _: QueryHandle<[CatalogMetadataField]> = session.query(key)
        session.apply(CatalogWriteEffects(lists: [.counts]))
        await session.loadOpeningReads()
        await session.settleWrites()
        #expect(store.script.calls(CoreMethod.listMetadataFields).count == baseline)
        #expect(recounts == 0)
    }

    @Test func closeWaitsForTheOpeningReads() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        var resume: CheckedContinuation<Void, Never>?
        session.onNavCountsMoved = {
            await withCheckedContinuation { resume = $0 }
        }
        let opening = Task { await session.loadOpeningReads() }
        while resume == nil { await Task.yield() }
        let closing = Task { await session.close() }
        for _ in 0 ..< 20 { await Task.yield() }
        #expect(store.script.calls(CoreMethod.closeCatalogSession).isEmpty)
        resume?.resume()
        await closing.value
        await opening.value
        #expect(store.script.calls(CoreMethod.closeCatalogSession).count == 1)
    }

    private struct SharedListFailure: Error {}

    private var propertiesKey: CatalogQueryKey { .propertiesWorkspace(project: ProjectKey(projectDir: projectDir)) }

    /// T-1 (AC-1.5, D-2): the opening reads start the five shared lists and wait for none of them.
    @Test func openingReadsStartTheSharedListsAndWaitForNone() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let hold = store.script.hold(CoreMethod.getPropertiesWorkspace)
        hold.isOn = true
        await session.loadOpeningReads()
        for list in WorkspaceSharedList.allCases {
            #expect(session.inputRevision(list.key(project: session.projectKey)) >= 0)
        }
        #expect(session.unloadedSharedLists(among: WorkspaceSharedList.allCases).isEmpty)
        await hold.untilSuspended(1)
        hold.release()
        await session.settleWrites()
        #expect(session.unloadedSharedLists(among: WorkspaceSharedList.allCases).isEmpty)
    }

    /// T-2 (AC-1.1, AC-1.3, AC-2.7, AC-2.8): a shared list that fails to load is toasted once; a read
    /// that fails again says nothing; a retry reads as loading, not as unloaded.
    @Test func aFailedSharedListIsToastedOnce() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: SharedListFailure())
        await session.loadOpeningReads()
        await session.settleWrites()
        #expect(session.toasts.entries.count == 1)
        let toast = session.toasts.entries.first
        #expect(toast?.tone == .danger)
        #expect(toast?.title == "A list did not load")
        #expect(toast?.message == "Provenencia could not read the Properties list. Pages that need it say so until it loads.")
        #expect(session.unloadedSharedLists(among: [.properties]) == [.properties])

        // The card has left, so a repeated report would show as a new one.
        for entry in session.toasts.entries { session.toasts.dismiss(entry.id) }
        let hold = store.script.hold(CoreMethod.getPropertiesWorkspace)
        hold.isOn = true
        let _: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        await hold.untilSuspended(1)
        #expect(session.unloadedSharedLists(among: [.properties]).isEmpty)
        hold.isOn = false
        hold.release()
        await session.settleWrites()
        #expect(session.unloadedSharedLists(among: [.properties]) == [.properties])
        #expect(session.toasts.entries.isEmpty)

        store.script.fail(CoreMethod.getPropertiesWorkspace, with: nil)
        let _: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        await session.settleWrites()
        #expect(session.unloadedSharedLists(among: [.properties]).isEmpty)
        #expect(session.toasts.entries.isEmpty)
    }

    /// T-3 (AC-1.2): two lists failing in the same open share one toast that names both, in case order.
    @Test func twoFailedListsShareOneToast() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: SharedListFailure())
        store.listConnectRulesError = SharedListFailure()
        await session.loadOpeningReads()
        await session.settleWrites()
        #expect(session.toasts.entries.count == 1)
        #expect(session.toasts.entries.first?.title == "Lists did not load")
        #expect(session.toasts.entries.first?.message
            == "Provenencia could not read the Properties list and the connect rules list. Pages that need them say so until they load.")
        #expect(session.unloadedSharedLists(among: WorkspaceSharedList.allCases) == [.properties, .connectRules])
    }

    /// T-4 (AC-1.4): a reload that fails behind a loaded value is not reported, and the list stays loaded.
    @Test func aFailedReloadBehindAValueIsNotReported() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let _: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        await session.settleWrites()
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: SharedListFailure())
        let _: QueryHandle<PropertiesSnapshot> = session.reread(propertiesKey)
        await session.settleWrites()
        #expect(session.toasts.entries.isEmpty)
        #expect(session.unloadedSharedLists(among: [.properties]).isEmpty)
    }

    @Test func closeClosesTheEngineSessionOnce() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        await session.close()
        await session.close()
        let calls = store.script.calls(CoreMethod.closeCatalogSession)
        #expect(calls.count == 1)
        #expect(calls.last?.arguments(as: String.self) == projectDir)
    }

    @Test func queryReadAndProgressReads() async {
        struct TestFailure: Error {}
        let handle = QueryHandle<Int>()
        #expect(handle.read.isLoading)
        handle.applySuccess(3)
        guard case .loaded(let value) = handle.read else {
            Issue.record("expected .loaded")
            return
        }
        #expect(value == 3)
        handle.applyFailure(TestFailure(), clearValue: true)
        guard case .failed(let error) = handle.read else {
            Issue.record("expected .failed")
            return
        }
        #expect(error is TestFailure)
        handle.applySuccess(4)
        handle.applyFailure(TestFailure(), clearValue: false)
        guard case .loaded(let kept) = handle.read else {
            Issue.record("expected .loaded with the kept value")
            return
        }
        #expect(kept == 4)

        let store = FakeStore()
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 3, observationCount: 5
        )
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("g-1", sourceID: "s1", name: "Default")]
        let session = makeSession(store: store)
        #expect(session.evidenceGraphCountsLoading)
        #expect(session.evidenceGraphProgress(graphID: "g-1") == nil)
        let progress: QueryHandle<[String: EvidenceGraphProgress]> = session.query(session.evidenceGraphProgressKey)
        let graphs: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        await waitForQuery(progress)
        await waitForQuery(graphs)
        #expect(session.evidenceGraphCountsLoading == false)
        #expect(session.evidenceGraphProgress(graphID: "g-1")?.subjectCount == 3)
    }

    @Test func queryReadingCarriesARefreshFailure() {
        struct TestFailure: Error {}
        let handle = QueryHandle<Int>()
        /// `reading` and `read` after each step: `reading` is .loading, .failed or .loaded with the
        /// value and whether a refresh failure sits beside it; `read` is .loading, .failed or .loaded.
        func expectReading(_ expected: Expected) {
            switch (handle.reading, expected) {
            case (.loading, .loading), (.failed, .failed): break
            case (.loaded(let value, let refreshFailure), .loaded(let wanted, let failed)):
                #expect(value == wanted)
                #expect((refreshFailure != nil) == failed)
            default: Issue.record("reading is not \(expected)")
            }
            switch (handle.read, expected) {
            case (.loading, .loading), (.failed, .failed): break
            case (.loaded(let value), .loaded(let wanted, _)): #expect(value == wanted)
            default: Issue.record("read is not \(expected)")
            }
        }
        expectReading(.loading)
        #expect(handle.failureRevision == 0)
        #expect(handle.isReading == false)

        handle.applyFailure(TestFailure(), clearValue: true)
        expectReading(.failed)
        guard case .failed(let error) = handle.reading else { return }
        #expect(error is TestFailure)
        #expect(handle.failureRevision == 1)

        // A retry after a first-load failure: `reading` holds the failure, `read` is loading.
        handle.beginLoading(keepingValue: false)
        guard case .failed = handle.reading else {
            Issue.record("expected .failed to hold during the retry")
            return
        }
        #expect(handle.read.isLoading)
        #expect(handle.isReading)

        handle.applySuccess(3)
        expectReading(.loaded(3, failed: false))
        #expect(handle.isReading == false)

        handle.applyFailure(TestFailure(), clearValue: false)
        handle.applyFailure(TestFailure(), clearValue: false)
        expectReading(.loaded(3, failed: true))
        #expect(handle.failureRevision == 3)

        // A retry behind a value keeps the value and the failure beside it.
        handle.beginLoading(keepingValue: true)
        expectReading(.loaded(3, failed: true))
        #expect(handle.isReading)

        handle.applySuccess(4)
        expectReading(.loaded(4, failed: false))

        handle.resetForInvalidation()
        expectReading(.loading)
    }

    private enum Expected {
        case loading
        case failed
        case loaded(Int, failed: Bool)
    }

    private struct ReloadFailure: Error {}

    /// The Sources section of `per-1` read, then a write moves it and its reload fails behind the
    /// rows it kept: the seeded rows, the session, the key and the handle.
    private func sourcesWithAFailedReload() async -> (
        seeded: [CatalogPersonClaimGroup], session: WorkspaceSession, key: CatalogQueryKey,
        handle: QueryHandle<CatalogPersonClaims>
    ) {
        let store = FakeStore()
        let seeded = claims(onGraph: "g1")
        store.seededPersonClaims["per-1"] = seeded
        store.seededConclusionDetails["per-1"] = catalogConclusionDetail("per-1")
        let session = makeSession(store: store)
        session.apply(location: .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil).withPageSection(.sources))
        let key = CatalogQueryKey.personClaims(project: session.projectKey, entityId: "per-1")
        let handle: QueryHandle<CatalogPersonClaims> = session.query(key)
        await waitForQuery(handle)
        if case .loaded(_, let clean) = handle.reading {
            #expect(clean == nil)
        } else {
            Issue.record("expected .loaded before the write")
        }

        store.script.fail(CoreMethod.listPersonClaims, with: ReloadFailure())
        session.apply(CatalogWriteEffects(handles: ["per-1"]))
        await session.settleWrites()
        return (seeded, session, key, handle)
    }

    /// P-5 (AC-1.1, AC-1.2): a section's reload that fails after a write keeps its rows and is
    /// read beside them; Try again reads it back to a clean value.
    @Test func aFailedSectionReloadIsReadBesideItsRows() async throws {
        let (seeded, session, key, handle) = await sourcesWithAFailedReload()
        guard case .loaded(let rows, let refreshFailure) = handle.reading else {
            Issue.record("expected the rows to stay")
            return
        }
        #expect(rows.groups == seeded)
        #expect(refreshFailure is ReloadFailure)
        #expect(handle.failureRevision == 1)

        (session.store as? FakeStore)?.script.fail(CoreMethod.listPersonClaims, with: nil)
        let _: QueryHandle<CatalogPersonClaims> = session.reread(key)
        await session.settleWrites()
        guard case .loaded(_, let after) = handle.reading else {
            Issue.record("expected .loaded after Try again")
            return
        }
        #expect(after == nil)
    }

    /// AC-1.3, D-2: a second failure of the same read is a new failure, so the notice speaks again.
    @Test func aSecondFailureBumpsTheFailureRevision() async throws {
        let (seeded, session, key, handle) = await sourcesWithAFailedReload()
        #expect(handle.failureRevision == 1)

        let _: QueryHandle<CatalogPersonClaims> = session.reread(key)
        await session.settleWrites()
        #expect(handle.failureRevision == 2)
        guard case .loaded(let rows, let refreshFailure) = handle.reading else {
            Issue.record("expected the rows to stay")
            return
        }
        #expect(rows.groups == seeded)
        #expect(refreshFailure != nil)
    }

    @Test func progressFailureReadsUnavailable() {
        struct TestFailure: Error {}
        let session = makeSession()
        let progress: QueryHandle<[String: EvidenceGraphProgress]> = session.query(session.evidenceGraphProgressKey)
        progress.applyFailure(TestFailure(), clearValue: true)
        let error = session.evidenceGraphCountsError
        #expect(error is TestFailure)
        #expect(
            SourcesGraphCounts(progress: nil, countsLoading: false, countsError: error)
                == .unavailable(message: L10n.Errors.message(for: TestFailure()))
        )

        let kept = EvidenceGraphProgress(graphId: "g-1", subjectCount: 3, observationCount: 5)
        progress.applySuccess(["g-1": kept])
        progress.applyFailure(TestFailure(), clearValue: false)
        #expect(
            SourcesGraphCounts(
                progress: session.evidenceGraphProgress(graphID: "g-1"),
                countsLoading: false,
                countsError: session.evidenceGraphCountsError
            ) == .counts(subjects: 3, observations: 5, filed: 0)
        )
    }

    @Test func loadsAndCachesValue() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let counter = Counter()

        let handle = session.ensureQuery(key) {
            counter.increment()
            return ["alpha"]
        }
        await waitForQuery(handle)
        #expect(handle.status == .ready)
        #expect(handle.value == ["alpha"])
        #expect(counter.count == 1)

        _ = session.ensureQuery(key) {
            counter.increment()
            return ["beta"]
        }
        await Task.yield()
        #expect(counter.count == 1)
        #expect(handle.value == ["alpha"])
    }

    @Test func dedupesConcurrentLoads() async {
        let session = makeSession()
        let key = CatalogQueryKey.metadataFieldsList(project: session.projectKey)
        let counter = Counter()
        let gate = Gate()

        let loads = (0..<2).map { _ in
            Task {
                _ = session.ensureQuery(key) {
                    counter.increment()
                    await gate.waitForOpen()
                    return ["shared"]
                }
            }
        }
        gate.open()
        for load in loads { await load.value }

        let handle: QueryHandle<[String]> = session.queryHandle(key)!
        await waitForQuery(handle)
        #expect(counter.count == 1)
        #expect(handle.status == .ready)
        #expect(handle.value == ["shared"])
    }

    @Test func invalidateTriggersReload() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourceTypesList(project: session.projectKey)
        let counter = Counter()

        let handle = session.ensureQuery(key) {
            counter.increment()
            return ["first"]
        }
        await waitForQuery(handle)
        #expect(counter.count == 1)

        session.invalidate(key)
        _ = session.ensureQuery(key) {
            counter.increment()
            return ["second"]
        }
        await waitForQuery(handle)
        #expect(counter.count == 2)
        #expect(handle.value == ["second"])
    }

    @Test func staleWhileRevalidate() async {
        let session = makeSession()
        let key = CatalogQueryKey.typeSuggestions(project: session.projectKey, typeId: "t1")
        let counter = Counter()
        let gate = Gate()

        let handle = session.ensureQuery(key) {
            counter.increment()
            return ["first"]
        }
        await waitForQuery(handle)

        session.invalidate(key)
        _ = session.ensureQuery(key) {
            counter.increment()
            await gate.waitForOpen()
            return ["second"]
        }

        #expect(handle.value == ["first"])
        #expect(handle.isFetching)
        gate.open()
        await waitForQuery(handle)
        #expect(handle.value == ["second"])
        #expect(handle.isFetching == false)
        #expect(counter.count == 2)
    }

    @Test func propagatesLoaderError() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: "missing")
        struct TestFailure: Error {}

        let handle = session.ensureQuery(key) {
            throw TestFailure()
        }
        await waitForQuery(handle)
        #expect(handle.status == .error)
        #expect(handle.error is TestFailure)
        #expect(handle.value == nil)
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
    }

    @Test func applyLocationSourcesRoot() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey

        session.apply(location: .sectionRoot(.sources))

        let sourcesHandle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: project)
        )
        let typesHandle: QueryHandle<[CatalogSourceType]>? = session.queryHandle(
            CatalogQueryKey.sourceTypesList(project: project)
        )
        let progressHandle: QueryHandle<[String: EvidenceGraphProgress]>? = session.queryHandle(
            CatalogQueryKey.evidenceGraphProgress(project: project)
        )
        let fieldsHandle: QueryHandle<[CatalogMetadataField]>? = session.queryHandle(
            CatalogQueryKey.metadataFieldsList(project: project)
        )
        #expect(sourcesHandle != nil)
        #expect(typesHandle != nil)
        #expect(progressHandle != nil)
        #expect(fieldsHandle == nil)

        await waitForQuery(sourcesHandle!)
        await waitForQuery(typesHandle!)
        await waitForQuery(progressHandle!)
        #expect(sourcesHandle?.value?.first?.title == "Alpha")
        #expect(typesHandle?.value?.first?.label == "Book")
    }

    @Test func applyLocationSourceDetail() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey

        session.apply(location: WorkspaceLocation(section: .sources, sourceId: "s1", title: "Alpha"))

        let listHandle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: project)
        )
        #expect(listHandle == nil)
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(
            CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        )
        #expect(workspaceHandle != nil)
        await waitForQuery(workspaceHandle!)
        #expect(workspaceHandle?.value?.source.id == "s1")
    }

    @Test func applyLocationSourceTypesWithSelection() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey

        session.apply(location: WorkspaceLocation(section: .sourceTypes, typeId: "t1", title: "Book"))

        let typesHandle: QueryHandle<[CatalogSourceType]>? = session.queryHandle(
            CatalogQueryKey.sourceTypesList(project: project)
        )
        let fieldsHandle: QueryHandle<[CatalogMetadataField]>? = session.queryHandle(
            CatalogQueryKey.metadataFieldsList(project: project)
        )
        let suggestionsHandle: QueryHandle<[CatalogTypeSuggestion]>? = session.queryHandle(
            CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        )
        #expect(typesHandle != nil)
        #expect(fieldsHandle != nil)
        #expect(suggestionsHandle != nil)

        await waitForQuery(typesHandle!)
        await waitForQuery(fieldsHandle!)
        await waitForQuery(suggestionsHandle!)
        #expect(suggestionsHandle?.value?.count == 1)
    }

    @Test func applyLocationIsNonBlocking() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey

        session.apply(location: .sectionRoot(.sources))
        let handle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: project)
        )
        #expect(handle?.status == .loading)

        await waitForQuery(handle!)
        #expect(handle?.status == .ready)
    }

    @Test func applyLocationCacheHit() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let location = WorkspaceLocation(section: .sources, sourceId: "s1")

        session.apply(location: location)
        let workspaceHandle: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(
            CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: "s1")
        )
        await waitForQuery(workspaceHandle!)

        store.sourcesByProject[projectDir] = [
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "", title: "Beta", description: ""),
        ]

        session.apply(location: location)
        await Task.yield()
        #expect(workspaceHandle?.value?.source.id == "s1")
    }

    @Test func loadsSourcesListViaFakeStore() async throws {
        let store = FakeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: "1", ref: "SRC-1", sourceTypeID: "", title: "A", description: ""),
        ]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)

        let handle = session.ensureQuery(key) {
            try await store.listSources(projectDir: projectDir)
        }
        await waitForQuery(handle)
        #expect(handle.status == .ready)
        #expect(handle.value?.count == 1)
        #expect(handle.value?.first?.ref == "SRC-1")
        #expect(store.heldCatalogProjectDir == projectDir)
    }

    @Test func applyCitationMutationReloadsGraphWithoutASecondQuery() async {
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
        ]
        store.subjectPositionsBySubject["sub-1"] = CatalogSubjectPosition(
            subjectID: "sub-1",
            gridX: 0,
            gridY: 0
        )
        let session = makeSession(store: store)
        let key = CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: "g-1")
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph
        ))
        let handle: QueryHandle<EvidenceGraphRows> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.observations.isEmpty == true)

        store.observationsByGraph["g-1"] = [
            CatalogObservation(
                id: "obs-1",
                ref: "OBS-1",
                citationID: "cit-1",
                subjectID: "sub-1",
                propertyID: "prop-name",
                polarity: "positive",
                valueText: "Alice",
                valueInteger: nil,
                valueDateID: "",
                valueNameID: "",
                valueSubjectID: "",
                valueTermID: "",
                propertyKey: "name",
                propertyLabel: "Name",
                propertyValueType: "name"
            ),
        ]
        session.apply(CatalogWriteEffects(evidenceGraphs: ["g-1"]))
        await waitForQuery(handle)
        #expect(handle.value?.observations.count == 1)
    }

    /// A Promote's effects reach a Persons list that isn't on screen as one read of the promoted
    /// handle, merged in: the list holds the new row, current, with no whole reload (AC-1.4, AC-1.5).
    @Test func applyPromoteMergesThePromotedPerson() async throws {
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
        ]
        let session = makeSession(store: store)
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .person))
        await waitForQuery(handle)
        #expect(handle.value?.isEmpty == true)

        let promoted = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")
        var row = keyedPerson(promoted.entity.id, 1)
        row.entity = promoted.entity
        store.seededConclusionSummaries[.person] = [.person(row)]
        session.apply(CatalogWriteEffects(handles: [promoted.entity.id], evidenceGraphs: ["g-1"]))
        await session.settleWrites()
        #expect(handle.value?.map(\.entity.ref) == [promoted.entity.ref])
        #expect(!handle.isStale)
        #expect(listCalls(store, .person) == [nil, [promoted.entity.id]])
    }

    /// The open section's reads stay visible, so a write revalidates them instead of marking
    /// them stale while they are on screen; the first section, stored as nil, reads nothing yet.
    /// While the first section (Vitals) reads nothing, the stored-nil case passes whether the
    /// place resolves `openPageSection` or the raw `pageSection`; the first PR that gives the
    /// first section a read must add that case's own key to this test's expectation, which then
    /// fails against the raw `pageSection`.
    @Test func applyPersonPageKeepsTheOpenSectionsReadsVisible() {
        let session = makeSession(store: FakeStore())
        let detail = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: "per-1")
        let person = WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil)
        session.apply(location: person.withPageSection(.family))
        #expect(session.visibleKeys.contains(.personFamily(project: session.projectKey, entityId: "per-1")))
        session.apply(location: person)
        #expect(session.visibleKeys == [detail])
    }

    /// A trigger marks Conclusion detail pages that aren't on screen stale,
    /// revalidates the one that is, and merges the touched rows into the Persons list (also off
    /// screen), which stays current.
    @Test func applyTriggerStalesHiddenDetailPagesAndRevalidatesTheVisibleOne() async throws {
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
        let first = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1")
        let second = store.seedPromotion(projectDir: projectDir, subjectID: "sub-2")
        // What Go would compose: both Persons unnamed, then the second named Jim Robins and listed first.
        func person(_ entity: CatalogCanonicalEntity, position: UInt8, named name: CatalogNameValue? = nil) -> CatalogConclusionSummary {
            var row = CatalogPersonSummary(
                entity: entity, name: name, nameValueCount: name == nil ? 0 : 1, titleSource: name == nil ? .ref : .name
            )
            row.listKey = CatalogListKey(last: name == nil, primary: Data([position]), ref: entity.id)
            return .person(row)
        }
        func detail(_ entity: CatalogCanonicalEntity, named name: CatalogNameValue? = nil) -> CatalogConclusionDetail {
            let field = name.map {
                ReconciledValueDisplayTests.field("single", [ReconciledValueDisplayTests.value(1, "kept", .name($0))])
            } ?? ReconciledValueDisplayTests.field("")
            return CatalogConclusionDetail(entity: entity, fields: [field], memberCount: 1)
        }
        let jim = CatalogNameValue(
            form: "Jim Robins",
            parts: [CatalogNameValuePart(value: "Jim", type: "given"), CatalogNameValuePart(value: "Robins", type: "surname")]
        )
        store.seededConclusionDetails[first.entity.id] = detail(first.entity)
        store.seededConclusionDetails[second.entity.id] = detail(second.entity)
        store.seededConclusionSummaries[.person] = [person(first.entity, position: 1), person(second.entity, position: 2)]
        let session = makeSession(store: store)
        let firstKey = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: first.entity.id)
        let secondKey = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: second.entity.id)
        let list: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .person))
        await waitForQuery(list)

        session.apply(location: .conclusionDetail(.person, entityId: first.entity.id, ref: first.entity.ref, title: nil))
        let firstHandle: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(firstKey))
        await waitForQuery(firstHandle)
        session.apply(location: .conclusionDetail(.person, entityId: second.entity.id, ref: second.entity.ref, title: nil))
        #expect(session.visibleKeys == [secondKey])
        let secondHandle: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(secondKey))
        await waitForQuery(secondHandle)
        #expect(secondHandle.value?.fields.first?.state == .empty)

        store.seededConclusionDetails[second.entity.id] = detail(second.entity, named: jim)
        store.seededConclusionSummaries[.person] = [person(second.entity, position: 1, named: jim), person(first.entity, position: 2)]
        session.apply(CatalogWriteEffects(handles: [first.entity.id, second.entity.id], evidenceGraphs: ["g-1"]))

        // Off screen: stale with its value kept, so it reloads only when next visited.
        let stale: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(firstKey)
        #expect(stale?.value != nil && stale?.isStale == true && stale?.isFetching == false)
        // On screen: revalidated in place.
        await waitForQuery(secondHandle)
        #expect(secondHandle.value?.fields.first?.state == .single)
        // The list is off screen: it merged the touched rows, so it is current and not stale.
        await session.settleWrites()
        #expect(!list.isStale)
        #expect(list.value?.first?.name?.form == "Jim Robins")
        let _: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(.conclusionList(project: session.projectKey, kind: .person))
        #expect(!list.isFetching)

        // Leaving for the list hides the second page too.
        session.apply(location: .sectionRoot(.persons))
        session.apply(CatalogWriteEffects(handles: [first.entity.id, second.entity.id], evidenceGraphs: ["g-1"]))
        let hidden: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(secondKey)
        #expect(hidden?.isStale == true && hidden?.isFetching == false)
        await waitForQuery(list)
        #expect(list.status == .ready)

        // Revisiting reloads behind the old value.
        session.apply(location: .conclusionDetail(.person, entityId: first.entity.id, ref: first.entity.ref, title: nil))
        let reloaded: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(firstKey))
        await waitForQuery(reloaded)
        #expect(reloaded.value?.entity == first.entity)
    }

    private func personSummary(_ id: String, revision: Int64, at: String = "") -> CatalogPersonSummary {
        CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: id, ref: "PER-\(id)", subjectTypeID: "t", label: ""),
            name: nil,
            nameValueCount: 0,
            updated: CatalogActivity(revision: revision, at: at)
        )
    }

    /// A Person row whose list key is `position` (Go's order, which the fake's reads keep).
    private func keyedPerson(_ id: String, _ position: UInt8) -> CatalogPersonSummary {
        var row = personSummary(id, revision: 1)
        row.listKey = CatalogListKey(last: false, primary: Data([position]), ref: id)
        return row
    }

    private func eventSummary(_ id: String) -> CatalogEventSummary {
        CatalogEventSummary(
            entity: CatalogCanonicalEntity(id: id, ref: "EVT-\(id)", subjectTypeID: "t", label: ""),
            title: CatalogEventTitle(rule: .ref, ref: "EVT-\(id)")
        )
    }

    private func placeSummary(_ id: String) -> CatalogPlaceSummary {
        CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: id, ref: "PLC-\(id)", subjectTypeID: "t", label: "")
        )
    }

    /// An Organization row whose list key is `position` (Go's order, which the fake's reads keep).
    private func keyedOrganization(_ id: String, _ position: UInt8) -> CatalogOrganizationSummary {
        CatalogOrganizationSummary(
            entity: CatalogCanonicalEntity(id: id, ref: "ORG-\(id)", subjectTypeID: "t", label: ""),
            listKey: CatalogListKey(last: false, primary: Data([position]), ref: id)
        )
    }

    /// A write that reports its activity moves the cached rows it names, in
    /// place: no list load starts, an older or empty activity moves nothing, and
    /// a load already in flight is restarted so its old answer cannot win.
    @Test func applyEffectsPatchesLastUpdatedInPlace() async throws {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        let sources = CatalogQueryKey.sourcesList(project: session.projectKey)
        let at = "2026-10-15T16:00:00Z"
        session.setQueryValue(people, value: CatalogListRows([personSummary("e1", revision: 10), personSummary("e2", revision: 9)]))
        session.setQueryValue(sources, value: [
            CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: "",
                          updated: CatalogActivity(revision: 5)),
        ])
        let list: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        let sourceList: QueryHandle<[CatalogSource]> = try #require(session.queryHandle(sources))

        // AC-2.5: only e1 moves, and nothing loads.
        session.apply(CatalogWriteEffects(handleScopes: ["e1"], activity: CatalogActivity(revision: 12, at: at)))
        #expect(list.value?.map(\.updated) == [CatalogActivity(revision: 12, at: at), CatalogActivity(revision: 9)])
        #expect(!list.isFetching)
        // An older revision, and revision 0, change nothing.
        session.apply(CatalogWriteEffects(handleScopes: ["e1"], activity: CatalogActivity(revision: 11, at: "x")))
        session.apply(CatalogWriteEffects(handleScopes: ["e1", "e2"], activity: CatalogActivity()))
        #expect(list.value?.map(\.updated) == [CatalogActivity(revision: 12, at: at), CatalogActivity(revision: 9)])

        // AC-2.5b: a Source moves and the Sources list is neither loaded nor marked stale.
        session.apply(CatalogWriteEffects(sourceScopes: ["s1"], activity: CatalogActivity(revision: 12, at: at)))
        #expect(sourceList.value?.first?.updated == CatalogActivity(revision: 12, at: at))
        #expect(!sourceList.isFetching)
        let _: QueryHandle<[CatalogSource]> = session.query(sources)
        await Task.yield()
        #expect(!sourceList.isFetching)
        #expect(sourceList.value?.first?.updated.revision == 12)

        // AC-2.5c: a load in flight is cancelled and restarted.
        session.invalidate(people)
        let oldRows = CatalogListRows([personSummary("e1", revision: 10)])
        let slow = session.ensureQuery(people) {
            try await Task.sleep(nanoseconds: 200_000_000)
            return oldRows
        }
        #expect(slow.isFetching)
        session.apply(CatalogWriteEffects(handleScopes: ["e2"], activity: CatalogActivity(revision: 20, at: at)))
        #expect(list.value?.last?.updated == CatalogActivity(revision: 20, at: at))
        #expect(list.isFetching)
        try await Task.sleep(nanoseconds: 300_000_000)
        await waitForQuery(list)
        // The restarted load answered from the store (empty), not the slow loader's old rows.
        #expect(list.value?.isEmpty == true)
    }

    /// A write that deletes the shown entity applies with every key hidden and then leaves the
    /// page, so the next place's list loads once and the entity's own keys are dropped.
    @Test func applyLeavingPageLoadsTheNextListOnce() async throws {
        let store = FakeStore()
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        let detail = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: "h-maria")
        session.apply(location: .conclusionDetail(.person, entityId: "h-maria", ref: "PER-8JD2L", title: "Maria"))
        session.setQueryValue(people, value: CatalogListRows([personSummary("h-maria", revision: 10)]))
        session.invalidate(people)
        let warmed: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(detail)
        #expect(warmed != nil)

        var left = false
        session.apply(
            CatalogWriteEffects(
                handles: ["h-maria"], deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["h-maria"])]
            ),
            leavingPage: {
                left = true
                session.apply(location: .sectionRoot(.persons))
            }
        )
        #expect(left)
        let list: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        await waitForQuery(list)
        #expect(listCalls(store, .person) == [nil])
        let evicted: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(detail)
        #expect(evicted == nil)
    }

    /// A write that names a handle re-reads just that row in each loaded list, on screen or not
    /// (AC-1.3, AC-1.5): the lists merge it in, are not marked stale, and a `query` starts no load.
    @Test func hiddenListsMergeTouchedRows() async throws {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let people = CatalogQueryKey.conclusionList(project: project, kind: .person)
        let events = CatalogQueryKey.conclusionList(project: project, kind: .event)
        let places = CatalogQueryKey.conclusionList(project: project, kind: .place)
        let organizations = CatalogQueryKey.conclusionList(project: project, kind: .organization)
        session.setQueryValue(people, value: CatalogListRows([personSummary("e1", revision: 1)]))
        session.setQueryValue(events, value: CatalogListRows([eventSummary("e1")]))
        session.setQueryValue(places, value: CatalogListRows([placeSummary("e1")]))
        session.setQueryValue(organizations, value: CatalogListRows([keyedOrganization("e1", 1)]))
        let peopleHandle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        let eventsHandle: QueryHandle<CatalogListRows<CatalogEventSummary>> = try #require(session.queryHandle(events))
        let placesHandle: QueryHandle<CatalogListRows<CatalogPlaceSummary>> = try #require(session.queryHandle(places))
        let organizationsHandle: QueryHandle<CatalogListRows<CatalogOrganizationSummary>> = try #require(
            session.queryHandle(organizations)
        )

        // The store has no `e1` row, so each list drops it.
        session.apply(CatalogWriteEffects(handles: ["e1"]))
        await session.settleWrites()
        #expect(listCalls(store, .person) == [["e1"]])
        #expect(listCalls(store, .event) == [["e1"]])
        #expect(listCalls(store, .place) == [["e1"]])
        #expect(listCalls(store, .organization) == [["e1"]])
        #expect(
            peopleHandle.value?.isEmpty == true && eventsHandle.value?.isEmpty == true
                && placesHandle.value?.isEmpty == true && organizationsHandle.value?.isEmpty == true
        )
        #expect(!peopleHandle.isStale && !eventsHandle.isStale && !placesHandle.isStale && !organizationsHandle.isStale)
        let _: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(people)
        let _: QueryHandle<CatalogListRows<CatalogEventSummary>> = session.query(events)
        let _: QueryHandle<CatalogListRows<CatalogPlaceSummary>> = session.query(places)
        let _: QueryHandle<CatalogListRows<CatalogOrganizationSummary>> = session.query(organizations)
        #expect(
            !peopleHandle.isFetching && !eventsHandle.isFetching && !placesHandle.isFetching
                && !organizationsHandle.isFetching
        )
        #expect(listCalls(store, .person) == [["e1"]])
    }

    /// A write that touches a third organization merges its row into the cached list where its key
    /// falls, by one read of that id for the organization kind (AC-1.6).
    @Test func organizationsListMergesAPromotedRow() async throws {
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionSummaries[.organization] = [
            .organization(keyedOrganization("o1", 1)), .organization(keyedOrganization("o2", 3)),
        ]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .organization)
        session.apply(location: .sectionRoot(.organizations))
        let handle: QueryHandle<CatalogListRows<CatalogOrganizationSummary>> = try #require(session.queryHandle(key))
        await waitForQuery(handle)
        #expect(handle.value?.map(\.id) == ["o1", "o2"])

        store.seededConclusionSummaries[.organization] = [
            .organization(keyedOrganization("o1", 1)), .organization(keyedOrganization("o3", 2)),
            .organization(keyedOrganization("o2", 3)),
        ]
        session.apply(CatalogWriteEffects(handles: ["o3"]))
        await session.settleWrites()
        #expect(handle.value?.map(\.id) == ["o1", "o3", "o2"])
        let last = try #require(store.script.calls(CoreMethod.listConclusionSummaries).last?.arguments(as: ListCall.self))
        #expect(last.kind == .organization && last.ids == ["o3"])
    }

    /// A row of another kind in a list's response is dropped, not mixed in.
    @Test func conclusionRowDropsOtherKinds() {
        let place = CatalogConclusionSummary.place(placeSummary("p1"))
        #expect(CatalogOrganizationSummary(place) == nil)
        #expect(CatalogPlaceSummary(place) == placeSummary("p1"))
        #expect(CatalogPersonSummary(place) == nil)
        #expect(CatalogEventSummary(place) == nil)
    }

    /// A list key puts a re-read row where Go says (AC-1.1, AC-1.2): the visible list asks the
    /// store once, for the write's touched ids, and the moved row lands after its new neighbour.
    @Test func visibleListsReReadOnlyTouchedRows() async throws {
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionSummaries[.person] = [keyedPerson("p1", 1), keyedPerson("p2", 2), keyedPerson("p3", 3)].map { .person($0) }
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        session.apply(location: .sectionRoot(.persons))
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        await waitForQuery(handle)
        #expect(handle.value?.map(\.id) == ["p1", "p2", "p3"])

        store.seededConclusionSummaries[.person] = [keyedPerson("p1", 1), keyedPerson("p2", 4), keyedPerson("p3", 3)].map { .person($0) }
        session.apply(CatalogWriteEffects(handles: ["p2"], summaryHandles: ["e9"]))
        #expect(handle.isFetching)
        await session.settleWrites()
        #expect(listCalls(store, .person) == [nil, ["p2", "e9"]])
        #expect(handle.value?.map(\.id) == ["p1", "p3", "p2"])
        #expect(!handle.isFetching && !handle.isStale)
    }

    /// AC-1.6: a failed re-read goes through the hidden policy, as a failed `.merged` does.
    @Test func listReReadFailureFollowsTheHiddenPolicy() async throws {
        struct Boom: Error {}
        // On screen: the list reloads whole, and that read fails too.
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionSummaries[.person] = [keyedPerson("p1", 1), keyedPerson("p2", 2)].map { .person($0) }
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        session.apply(location: .sectionRoot(.persons))
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        await waitForQuery(handle)
        store.script.fail(CoreMethod.listConclusionSummaries, with: Boom())
        session.apply(CatalogWriteEffects(handles: ["p2"]))
        await session.settleWrites()
        #expect(listCalls(store, .person) == [nil, ["p2"], nil])
        #expect(handle.status == .error)
        #expect(handle.value?.map(\.id) == ["p1", "p2"])

        // Off screen: the list is marked stale and reloads on its next showing.
        let hiddenStore = FakeStore()
        seedStore(hiddenStore)
        hiddenStore.script.fail(CoreMethod.listConclusionSummaries, with: Boom())
        let hiddenSession = makeSession(store: hiddenStore)
        let hiddenKey = CatalogQueryKey.conclusionList(project: hiddenSession.projectKey, kind: .person)
        hiddenSession.setQueryValue(hiddenKey, value: CatalogListRows([keyedPerson("p1", 1), keyedPerson("p2", 2)]))
        let hidden: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(hiddenSession.queryHandle(hiddenKey))
        hiddenSession.apply(CatalogWriteEffects(handles: ["p2"]))
        await hiddenSession.settleWrites()
        #expect(listCalls(hiddenStore, .person) == [["p2"]])
        #expect(hidden.isStale)
        #expect(hidden.value?.map(\.id) == ["p1", "p2"])
    }

    /// S18-07: a patch on a list whose reload failed changes its rows and keeps the failure and the
    /// owed reload; the next visit reloads it.
    @Test func aPatchKeepsAFailedReloadOwed() async throws {
        struct Boom: Error {}
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionSummaries[.person] = [keyedPerson("p1", 1), keyedPerson("p2", 2)].map { .person($0) }
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        session.apply(location: .sectionRoot(.persons))
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        await waitForQuery(handle)
        store.script.fail(CoreMethod.listConclusionSummaries, with: Boom())
        session.apply(CatalogWriteEffects(lists: [.propertyVocabulary]))
        await session.settleWrites()
        #expect(handle.status == .error)
        #expect(handle.isStale)

        let revision = handle.revision
        let at = "2026-12-01T00:00:00Z"
        session.apply(CatalogWriteEffects(handleScopes: ["p1"], activity: CatalogActivity(revision: 99, at: at)))
        await session.settleWrites()
        #expect(handle.revision > revision)
        #expect(handle.value?.first?.updated == CatalogActivity(revision: 99, at: at))
        #expect(handle.status == .error)
        #expect(handle.failure is Boom)
        #expect(handle.isStale)

        store.script.fail(CoreMethod.listConclusionSummaries, with: nil)
        let reads = listCalls(store, .person).count
        let _: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(people)
        await waitForQuery(handle)
        #expect(listCalls(store, .person).count == reads + 1)
        #expect(handle.status == .ready)
        #expect(handle.failure == nil)
        #expect(!handle.isStale)
    }

    /// AC-1.7: a label edit reloads a visible list whole and marks a hidden one stale; neither
    /// makes a partial read.
    @Test func labelEditReloadsOrStalesListsWithNoPartialRead() async throws {
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionSummaries[.person] = [keyedPerson("p1", 1), keyedPerson("p2", 2)].map { .person($0) }
        let session = makeSession(store: store)
        let people = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .person)
        let events = CatalogQueryKey.conclusionList(project: session.projectKey, kind: .event)
        session.apply(location: .sectionRoot(.persons))
        let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        await waitForQuery(handle)
        session.setQueryValue(events, value: CatalogListRows([eventSummary("e1")]))
        let hidden: QueryHandle<CatalogListRows<CatalogEventSummary>> = try #require(session.queryHandle(events))

        session.apply(CatalogWriteEffects(handles: ["p2"], lists: [.propertyVocabulary]))
        await session.settleWrites()
        #expect(listCalls(store, .person) == [nil, nil])
        #expect(listCalls(store, .event).isEmpty)
        #expect(hidden.isStale)
    }

    /// A Source-page write reports its effects: the Sources row is patched in
    /// place, the three conclusion lists are neither reloaded nor re-read unless
    /// the write reports handles (then each merges just those rows), and the
    /// page's own workspace takes the rows the write returned with no reload.
    @Test func sourceWriteEffectsPatchSourcesAndMergeOnlyTouchedListRows() async throws {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let sources = CatalogQueryKey.sourcesList(project: project)
        let people = CatalogQueryKey.conclusionList(project: project, kind: .person)
        let events = CatalogQueryKey.conclusionList(project: project, kind: .event)
        let places = CatalogQueryKey.conclusionList(project: project, kind: .place)
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        session.apply(location: WorkspaceLocation(section: .sources, sourceId: "s1", title: "Alpha"))
        let workspace: QueryHandle<CatalogSourceWorkspace> = try #require(session.queryHandle(workspaceKey))
        await waitForQuery(workspace)
        session.setQueryValue(sources, value: [
            CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
        ])
        session.setQueryValue(people, value: CatalogListRows([personSummary("e1", revision: 1)]))
        session.setQueryValue(events, value: CatalogListRows([eventSummary("e1")]))
        session.setQueryValue(places, value: CatalogListRows([placeSummary("e1")]))
        let sourcesHandle: QueryHandle<[CatalogSource]> = try #require(session.queryHandle(sources))
        let peopleHandle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
        let eventsHandle: QueryHandle<CatalogListRows<CatalogEventSummary>> = try #require(session.queryHandle(events))
        let placesHandle: QueryHandle<CatalogListRows<CatalogPlaceSummary>> = try #require(session.queryHandle(places))
        func listsAreQuiet() -> Bool {
            !sourcesHandle.isFetching && !peopleHandle.isFetching && !eventsHandle.isFetching
                && !placesHandle.isFetching
        }

        // AC-2.11: a note. Sources row patched; the conclusion lists untouched
        // and not stale; the page's workspace holds the note, read again by no one.
        let first = CatalogActivity(revision: 12, at: "2026-10-15T16:00:00Z")
        let note = CatalogSourceNote(id: "n1", sourceID: "s1", body: "A note", authorDisplayName: "A", createdAt: "")
        session.apply(
            CatalogWriteEffects(sourceScopes: ["s1"], activity: first),
            .wroteSourcePage(sourceId: "s1", writes: [.note(note)])
        )
        #expect(sourcesHandle.value?.first?.updated == first)
        #expect(listsAreQuiet())
        let _: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(people)
        let _: QueryHandle<CatalogListRows<CatalogEventSummary>> = session.query(events)
        let _: QueryHandle<CatalogListRows<CatalogPlaceSummary>> = session.query(places)
        let _: QueryHandle<[CatalogSource]> = session.query(sources)
        #expect(listsAreQuiet())
        #expect(!workspace.isFetching)
        #expect(workspace.value?.notes == [note])

        // AC-2.12: a credibility change reports the handle. Each hidden list re-reads just that row
        // (the fake has none, so it is dropped) and stays current; the Sources row still patches.
        let second = CatalogActivity(revision: 13, at: "2026-10-15T16:05:00Z")
        session.apply(
            CatalogWriteEffects(handles: ["e1"], sourceScopes: ["s1"], activity: second),
            .wroteSourcePage(sourceId: "s1", writes: [])
        )
        #expect(sourcesHandle.value?.first?.updated == second)
        await session.settleWrites()
        #expect(listsAreQuiet())
        #expect(listCalls(store, .person).last == .some(["e1"]))
        #expect(listCalls(store, .event).last == .some(["e1"]))
        #expect(listCalls(store, .place).last == .some(["e1"]))
        #expect(!peopleHandle.isStale && !eventsHandle.isStale && !placesHandle.isStale)
        let _: QueryHandle<CatalogListRows<CatalogPersonSummary>> = session.query(people)
        #expect(!peopleHandle.isFetching)
        let _: QueryHandle<[CatalogSource]> = session.query(sources)
        #expect(!sourcesHandle.isFetching)

        // AC-2.12, on screen: a Conclusion page showing the reported handle reloads.
        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil))
        let detailKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let detail: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(detailKey))
        await waitForQuery(detail)
        session.apply(
            CatalogWriteEffects(handles: ["e1"], sourceScopes: ["s1"], activity: CatalogActivity(revision: 14, at: "2026-10-15T16:10:00Z")),
            .wroteSourcePage(sourceId: "s1", writes: [])
        )
        // The page has no value in the fake, so a reload shows as loading.
        #expect(detail.status == .loading)
        await waitForQuery(detail)
    }

    /// A note moves the Source's last activity and nothing it reads as
    /// evidence: the Properties workspace, the Source graph, and the citations
    /// stay warm and current (D-25, D-26).
    @Test func sourceNoteLeavesEvidenceReadsAlone() async throws {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let sources = CatalogQueryKey.sourcesList(project: project)
        let propertiesKey = CatalogQueryKey.propertiesWorkspace(project: project)
        let graphKey = CatalogQueryKey.evidenceGraph(project: project, graphId: "g-1")
        let citationsKey = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g-1", artifactId: "a1")
        session.setQueryValue(sources, value: [
            CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
        ])
        session.setQueryValue(propertiesKey, value: PropertiesSnapshot.empty)
        session.setQueryValue(graphKey, value: EvidenceGraphRows(graphId: "g-1"))
        session.setQueryValue(citationsKey, value: [CatalogListedCitation]())
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let workspace: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        await waitForQuery(workspace)
        let activity = CatalogActivity(revision: 12, at: "2026-10-15T16:00:00Z")
        let note = CatalogSourceNote(id: "n1", sourceID: "s1", body: "A note", authorDisplayName: "A", createdAt: "")

        session.apply(
            CatalogWriteEffects(sourceScopes: ["s1"], activity: activity),
            .wroteSourcePage(sourceId: "s1", writes: [.note(note)])
        )

        let list: QueryHandle<[CatalogSource]> = try #require(session.queryHandle(sources))
        #expect(list.value?.first?.updated == activity)
        #expect(!workspace.isFetching)
        #expect(workspace.value?.notes == [note])
        // Nothing is fetching, and a `query` finds nothing stale to reload.
        let properties: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        let graph: QueryHandle<EvidenceGraphRows> = session.query(graphKey)
        let citations: QueryHandle<[CatalogListedCitation]> = session.query(citationsKey)
        #expect(!properties.isFetching && !graph.isFetching && !citations.isFetching)
    }

    /// T-13 (D-3): a Citation board write patches the listed Citation's board in every cached list that
    /// holds it, with no reload; another Citation and an unknown id are left alone.
    @Test func citationBoardWritePatchesTheList() async throws {
        let store = FakeStore()
        let session = makeSession(store: store)
        let key = CatalogQueryKey.citationsByArtifact(project: session.projectKey, graphId: "g-1", artifactId: "a1")
        func listed(_ id: String, metadata: [CatalogMetadataEntry] = []) -> CatalogListedCitation {
            CatalogListedCitation(
                citation: CatalogCitation(
                    id: id, ref: "CIT-\(id)", artifactID: "a1", locatorJSON: "", transcription: "", description: "",
                    transcriptionUncertain: false, transcriptionNote: ""
                ),
                observationCount: 0, metadata: metadata
            )
        }
        let page = catalogMetadataField("f-page", label: "Page")
        let kept = [catalogMetadataEntry(page, "1")]
        session.setQueryValue(key, value: [listed("cit-1"), listed("cit-2", metadata: kept)])

        let written = [catalogMetadataEntry(page, "14")]
        session.apply(.empty, .wroteCitationBoard(citationId: "cit-1", entries: written))
        let handle: QueryHandle<[CatalogListedCitation]> = try #require(session.queryHandle(key))
        #expect(handle.value?.first { $0.id == "cit-1" }?.metadata == written)
        #expect(handle.value?.first { $0.id == "cit-2" }?.metadata == kept)
        #expect(!handle.isFetching)

        session.apply(.empty, .wroteCitationBoard(citationId: "cit-9", entries: written))
        #expect(handle.value?.map(\.id) == ["cit-1", "cit-2"])
        #expect(handle.value?.first { $0.id == "cit-2" }?.metadata == kept)
        #expect(!handle.isFetching)
    }

    private func claims(onGraph graphID: String) -> [CatalogPersonClaimGroup] {
        [CatalogPersonClaimGroup(
            sourceID: "s1", sourceRef: "SRC-1", title: "Alpha", sourceTypeID: "t1",
            claims: [CatalogPersonClaim(
                claimID: "c1", graphID: graphID, graphRef: "EG-1", graphName: "Default",
                subject: CatalogSubject(
                    id: "sub1", ref: "SUB-1", sourceID: "s1", subjectTypeID: "t", label: "Ada", description: ""
                ),
                observations: []
            )]
        )]
    }

    /// T-7 (AC-2.1): a write's touched handles revalidate only their own detail
    /// pages. A visible page reloads; a hidden one goes stale.
    @Test func touchedHandlesRevalidateOnlyTheirDetailPages() async {
        let store = FakeStore()
        seedStore(store)
        store.seededConclusionDetails = ["e1": catalogConclusionDetail("e1"), "e3": catalogConclusionDetail("e3")]
        let session = makeSession(store: store)
        let project = session.projectKey
        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: "One"))
        let first = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let third = CatalogQueryKey.conclusionDetail(project: project, entityId: "e3")
        let visible: QueryHandle<CatalogConclusionDetail> = session.query(first)
        let hidden: QueryHandle<CatalogConclusionDetail> = session.query(third)
        await waitForQuery(visible)
        await waitForQuery(hidden)

        let effects = CatalogWriteEffects(handles: ["e1", "e2"])
        #expect(session.revalidatedKeys(for: effects) == [first])
        session.apply(effects)
        #expect(visible.isFetching)
        await session.settleWrites()
        #expect(session.queryHandle(third) as QueryHandle<CatalogConclusionDetail>? != nil)

        session.apply(CatalogWriteEffects(handles: ["e3"]))
        let stale: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(third)
        #expect(stale?.isStale == true && stale?.isFetching == false)
    }

    /// A Promote's effects name the handles it filed: those handles' keys reload and the
    /// other people's cached pages are neither reloaded nor marked stale.
    @Test func promoteRevalidatesOnlyItsPeople() async throws {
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
        let a = store.seedPromotion(projectDir: projectDir, subjectID: "sub-1").entity
        let b = store.seedPromotion(projectDir: projectDir, subjectID: "sub-2").entity
        store.seededPersonClaims = [a.id: [], b.id: []]
        store.seededConclusionDetails = [
            a.id: CatalogConclusionDetail(entity: a, fields: [], memberCount: 1),
            b.id: CatalogConclusionDetail(entity: b, fields: [], memberCount: 1),
        ]
        let session = makeSession(store: store)
        let aDetail = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: a.id)
        let bDetail = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: b.id)
        let aClaims = CatalogQueryKey.personClaims(project: session.projectKey, entityId: a.id)
        let bClaims = CatalogQueryKey.personClaims(project: session.projectKey, entityId: b.id)

        let bDetailHandle: QueryHandle<CatalogConclusionDetail> = session.query(bDetail)
        let bClaimsHandle: QueryHandle<CatalogPersonClaims> = session.query(bClaims)
        await waitForQuery(bDetailHandle)
        await waitForQuery(bClaimsHandle)
        session.apply(location: .conclusionDetail(.person, entityId: a.id, ref: a.ref, title: nil))
        let aDetailHandle: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(aDetail))
        await waitForQuery(aDetailHandle)
        let aClaimsHandle: QueryHandle<CatalogPersonClaims> = session.query(aClaims)
        await waitForQuery(aClaimsHandle)

        let effects = CatalogWriteEffects(handles: [a.id])
        #expect(Set(session.revalidatedKeys(for: effects)).isSuperset(of: [aDetail, aClaims]))
        #expect(Set(session.revalidatedKeys(for: effects)).isDisjoint(with: [bDetail, bClaims]))
        session.apply(effects)
        #expect(aDetailHandle.isFetching)
        await session.settleWrites()

        #expect(bDetailHandle.value != nil && !bDetailHandle.isStale && !bDetailHandle.isFetching)
        #expect(bClaimsHandle.value != nil && !bClaimsHandle.isStale && !bClaimsHandle.isFetching)
        #expect(session.queryHandle(bDetail) as QueryHandle<CatalogConclusionDetail>? != nil)
        #expect(session.queryHandle(bClaims) as QueryHandle<CatalogPersonClaims>? != nil)
    }

    /// T-8 (AC-2.6): a key that two refreshes and a mutation all name is
    /// revalidated once. A hidden `.personClaims` key is marked stale by the pass
    /// that names it, and nothing loads it.
    @Test func aKeyInvalidatedAndRefreshedRevalidatesOnce() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let key = CatalogQueryKey.personClaims(project: project, entityId: "e1")
        session.setQueryValue(key, value: CatalogPersonClaims(
            groups: claims(onGraph: "g1"), inputs: CatalogPageInputs(handles: ["e1"], evidenceGraphs: ["g1"])
        ))
        let effects = CatalogWriteEffects(handles: ["e1"], evidenceGraphs: ["g1"], lists: [.propertyVocabulary])

        #expect(session.revalidatedKeys(for: effects) == [key])
        session.apply(effects)
        await session.settleWrites()
        let hidden: QueryHandle<CatalogPersonClaims>? = session.queryHandle(key)
        #expect(hidden?.value != nil && hidden?.isStale == true && hidden?.isFetching == false)
    }

    /// T-9 (AC-1.5): person claims follow their handle and the graphs their
    /// value was built from; the detail follows the handle.
    @Test func personClaimsFollowHandlesAndGraphs() {
        let session = makeSession()
        let project = session.projectKey
        let claimsKey = CatalogQueryKey.personClaims(project: project, entityId: "e1")
        let detailKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        session.setQueryValue(claimsKey, value: CatalogPersonClaims(
            groups: claims(onGraph: "g1"), inputs: CatalogPageInputs(evidenceGraphs: ["g1"], sources: ["s1"])
        ))
        session.setQueryValue(detailKey, value: catalogConclusionDetail("e1"))

        #expect(session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g1"])) == [claimsKey])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(evidenceGraphs: ["g9"])).isEmpty)
        #expect(Set(session.revalidatedKeys(for: CatalogWriteEffects(handles: ["e1"]))) == [claimsKey, detailKey])
    }

    /// T-7 (AC-3.1, AC-3.2): a write that deleted a handle drops that handle's
    /// hidden keys of the kinds that declare it, and leaves a visible key to
    /// reload.
    @Test func deletedEntitiesLoseTheirHiddenKeys() async {
        let store = FakeStore()
        store.seededConclusionDetails = ["e1": catalogConclusionDetail("e1"), "e3": catalogConclusionDetail("e3")]
        let session = makeSession(store: store)
        let project = session.projectKey
        let detail1 = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let family1 = CatalogQueryKey.personFamily(project: project, entityId: "e1")
        let claims1 = CatalogQueryKey.personClaims(project: project, entityId: "e1")
        let detail3 = CatalogQueryKey.conclusionDetail(project: project, entityId: "e3")
        let sourceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "e1")
        session.setQueryValue(detail1, value: catalogConclusionDetail("e1"))
        session.setQueryValue(family1, value: CatalogPersonFamily(units: []))
        session.setQueryValue(claims1, value: CatalogPersonClaims(groups: claims(onGraph: "g1")))
        session.setQueryValue(detail3, value: catalogConclusionDetail("e3"))
        session.setQueryValue(sourceKey, value: CatalogSourceWorkspace(
            source: CatalogSource(id: "e1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
            notes: [], metadata: [], artifacts: [], credibility: nil
        ))
        session.apply(location: .sectionRoot(.persons))

        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["e1"])]))
        #expect(session.queryHandle(detail1) as QueryHandle<CatalogConclusionDetail>? == nil)
        #expect(session.queryHandle(family1) as QueryHandle<CatalogPersonFamily>? == nil)
        #expect(session.queryHandle(claims1) as QueryHandle<CatalogPersonClaims>? == nil)
        let untouched: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(detail3)
        #expect(untouched != nil && untouched?.isStale == false)
        #expect(session.queryHandle(sourceKey) as QueryHandle<CatalogSourceWorkspace>? != nil)

        session.apply(location: .conclusionDetail(.person, entityId: "e3", ref: "PER-e3", title: nil))
        await session.settleWrites()
        store.seededConclusionDetails["e3"] = nil
        session.apply(CatalogWriteEffects(
            handles: ["e3"], deleted: [CatalogWriteEffectsDeleted(entity: .handle, ids: ["e3"])]
        ))
        let visible: QueryHandle<CatalogConclusionDetail>? = session.queryHandle(detail3)
        #expect(visible != nil && visible?.isFetching == true)
        await session.settleWrites()
        #expect(ReadPresentation(visible!.reading, isFetching: false, gone: .conclusionNotFound) { $0.entity.id } == .gone)
    }

    /// T-3 (AC-2.1, AC-2.2): a page visited and then hidden goes stale on a write
    /// naming it; going Back shows its old value while it reloads.
    @Test func backToAStalePageShowsItsValueWhileItRefreshes() async throws {
        let store = FakeStore()
        store.seededConclusionDetails = ["e1": catalogConclusionDetail("e1"), "e3": catalogConclusionDetail("e3")]
        store.seededPersonFamilies = ["e1": CatalogPersonFamily(units: [])]
        let session = makeSession(store: store)
        let project = session.projectKey
        let detailKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let familyKey = CatalogQueryKey.personFamily(project: project, entityId: "e1")
        let e1 = WorkspaceLocation.conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil)

        session.apply(location: e1.withPageSection(.family))
        await session.settleWrites()
        session.apply(location: e1)
        await session.settleWrites()
        session.apply(location: .conclusionDetail(.person, entityId: "e3", ref: "PER-e3", title: nil))
        await session.settleWrites()
        session.apply(CatalogWriteEffects(handles: ["e1"]))

        let detailHandle: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(detailKey))
        let familyHandle: QueryHandle<CatalogPersonFamily> = try #require(session.queryHandle(familyKey))
        #expect(detailHandle.isStale && !detailHandle.isFetching)
        #expect(familyHandle.isStale && !familyHandle.isFetching)

        var updated = catalogConclusionDetail("e1")
        updated.memberCount = 2
        store.seededConclusionDetails["e1"] = updated
        session.apply(location: e1)
        #expect(detailHandle.value == catalogConclusionDetail("e1"))
        #expect(detailHandle.isFetching)
        await session.settleWrites()
        #expect(detailHandle.value == updated)
        #expect(!detailHandle.isStale)
    }

    /// T-8 (AC-3.3): a stale page of an entity that is gone reloads into S16-04's
    /// reading, which the page presents as gone.
    @Test func aStaleReloadOfAGoneEntityReadsAsGone() async throws {
        let store = FakeStore()
        store.seededConclusionDetails = ["e1": catalogConclusionDetail("e1")]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.conclusionDetail(project: session.projectKey, entityId: "e1")
        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil))
        await session.settleWrites()
        session.apply(location: .sectionRoot(.persons))
        session.apply(CatalogWriteEffects(handles: ["e1"]))

        store.seededConclusionDetails = [:]
        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil))
        await session.settleWrites()

        let handle: QueryHandle<CatalogConclusionDetail> = try #require(session.queryHandle(key))
        guard case .loaded(_, let refreshFailure) = handle.reading else {
            Issue.record("expected a loaded reading, got \(handle.reading)")
            return
        }
        #expect(refreshFailure != nil)
        #expect(ReadPresentation(handle.reading, isFetching: false, gone: .conclusionNotFound) { $0.entity.id } == .gone)
    }

    /// T-9 (AC-4.1 - AC-4.4): at most 50 hidden entities keep their keys, the
    /// least recently shown go first, and the entity on screen keeps all of its
    /// keys, a section key its place does not warm included.
    @Test func hiddenConclusionPagesAreCappedAtFifty() async throws {
        let store = FakeStore()
        for index in 0...52 {
            store.seededConclusionDetails["e\(index)"] = catalogConclusionDetail("e\(index)")
        }
        store.seededPersonFamilies = ["e0": CatalogPersonFamily(units: []), "e1": CatalogPersonFamily(units: [])]
        let session = makeSession(store: store)
        let project = session.projectKey
        func detailKey(_ id: String) -> CatalogQueryKey { .conclusionDetail(project: project, entityId: id) }
        func familyKey(_ id: String) -> CatalogQueryKey { .personFamily(project: project, entityId: id) }
        func holds(_ key: CatalogQueryKey) -> Bool {
            (session.queryHandle(key) as QueryHandle<CatalogConclusionDetail>?) != nil
                || (session.queryHandle(key) as QueryHandle<CatalogPersonFamily>?) != nil
        }
        func show(_ id: String, _ section: ConclusionPageSection? = nil) async {
            session.apply(location: .conclusionDetail(.person, entityId: id, ref: "PER-\(id)", title: nil).withPageSection(section))
            await session.settleWrites()
            #expect(holds(detailKey(id)))
        }

        session.setQueryValue(detailKey("never"), value: catalogConclusionDetail("never"))
        await show("e0", .family)
        for index in 1...50 {
            await show("e\(index)")
        }
        #expect(!holds(detailKey("never")))
        #expect(holds(detailKey("e0")) && holds(familyKey("e0")))

        await show("e51")
        #expect(!holds(detailKey("e0")) && !holds(familyKey("e0")))
        for index in 1...50 {
            #expect(holds(detailKey("e\(index)")), "e\(index)")
        }

        session.setQueryValue(familyKey("e1"), value: CatalogPersonFamily(units: []))
        session.setQueryValue(detailKey("extra"), value: catalogConclusionDetail("extra"))
        await show("e1")
        #expect(!holds(detailKey("extra")))
        #expect(holds(familyKey("e1")))
        #expect(holds(detailKey("e2")))

        await show("e52")
        #expect(!holds(detailKey("e2")))
        #expect(holds(detailKey("e1")) && holds(familyKey("e1")))
        #expect(holds(detailKey("e3")))
    }

    /// T-1 (AC-1.1 - AC-1.3, AC-2.3): Source pages and Source type pages count toward the cap with
    /// handles and Evidence graphs; a graph never shown leaves first, and its Citation list with it.
    @Test func hiddenSourcePagesCountTowardTheCap() async {
        let store = FakeStore()
        store.sourcesByProject[projectDir] = (0...51).map {
            CatalogSource(id: "s\($0)", ref: "SRC-\($0)", sourceTypeID: "t1", title: "Source \($0)", description: "")
        }
        store.suggestionsByType["t1"] = []
        let session = makeSession(store: store)
        let project = session.projectKey
        func sourceKey(_ index: Int) -> CatalogQueryKey { .sourceWorkspace(project: project, sourceId: "s\(index)") }
        let typeKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        let graphKeys: [CatalogQueryKey] = [
            .evidenceGraph(project: project, graphId: "g0"),
            .citationsByArtifact(project: project, graphId: "g0", artifactId: "a1"),
        ]
        func holdsSource(_ index: Int) -> Bool { (session.queryHandle(sourceKey(index)) as QueryHandle<CatalogSourceWorkspace>?) != nil }
        func holdsType() -> Bool { (session.queryHandle(typeKey) as QueryHandle<[CatalogTypeSuggestion]>?) != nil }
        func holdsGraph(_ key: CatalogQueryKey) -> Bool {
            switch key.kind {
            case .fixed(.citationsByArtifact): (session.queryHandle(key) as QueryHandle<[CatalogListedCitation]>?) != nil
            default: (session.queryHandle(key) as QueryHandle<EvidenceGraphRows>?) != nil
            }
        }
        func showSource(_ index: Int) async {
            session.apply(location: WorkspaceLocation(section: .sources, sourceId: "s\(index)"))
            await session.settleWrites()
            #expect(holdsSource(index))
        }

        session.setQueryValue(graphKeys[0], value: EvidenceGraphRows(graphId: "g0"))
        session.setQueryValue(graphKeys[1], value: [CatalogListedCitation]())
        session.apply(location: WorkspaceLocation(section: .sourceTypes, typeId: "t1"))
        await session.settleWrites()
        #expect(holdsType())
        for index in 0...48 {
            await showSource(index)
        }
        // 50 hidden: the type, g0 and s0 ... s47; s48 is on screen.
        #expect(holdsType() && graphKeys.allSatisfy(holdsGraph) && holdsSource(0))

        await showSource(49)
        #expect(graphKeys.allSatisfy { !holdsGraph($0) })
        #expect(holdsType() && holdsSource(0))

        await showSource(50)
        #expect(!holdsType())
        #expect(holdsSource(0))

        await showSource(51)
        #expect(!holdsSource(0))
        for index in 1...51 {
            #expect(holdsSource(index), "s\(index)")
        }
    }

    /// T-2 (AC-2.1, AC-2.2): a deleted graph takes its hidden Citation lists, its camera and its
    /// Citations memory; another graph's stay.
    @Test func deletedGraphDropsItsCitationListsAndViewMemory() {
        let session = makeSession()
        let project = session.projectKey
        func holds(_ graphId: String, _ artifactId: String) -> Bool {
            let key = CatalogQueryKey.citationsByArtifact(project: project, graphId: graphId, artifactId: artifactId)
            return (session.queryHandle(key) as QueryHandle<[CatalogListedCitation]>?) != nil
        }
        for (graphId, artifactId) in [("g1", "a1"), ("g1", "a2"), ("g2", "a1")] {
            session.setQueryValue(
                .citationsByArtifact(project: project, graphId: graphId, artifactId: artifactId),
                value: [CatalogListedCitation]()
            )
        }
        let camera = GraphCanvasCamera(magnification: 0.5, contentOffset: CGPoint(x: 120, y: 80))
        let memory = EvidenceGraphCitationMemory().showing(artifactID: "a1")
        for graphId in ["g1", "g2"] {
            session.setGraphCamera(camera, for: graphId)
            session.setGraphCitations(memory, for: graphId)
        }

        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .evidenceGraph, ids: ["g1"])]))

        #expect(!holds("g1", "a1") && !holds("g1", "a2"))
        #expect(holds("g2", "a1"))
        #expect(session.graphCamera(for: "g1") == nil)
        #expect(session.graphCitations(for: "g1") == EvidenceGraphCitationMemory())
        #expect(session.graphCamera(for: "g2") == camera)
        #expect(session.graphCitations(for: "g2") == memory)
    }

    /// The keys that a write with these `effects` revalidates.
    private func named(_ session: WorkspaceSession, _ effects: CatalogWriteEffects) -> Set<CatalogQueryKey> {
        Set(session.revalidatedKeys(for: effects))
    }

    /// T-6 (AC-1.1, AC-2.1): the Family section follows each relation its value
    /// was built from, and no other handle.
    @Test func familyFollowsEachRelationItWasBuiltFrom() {
        let session = makeSession()
        let key = CatalogQueryKey.personFamily(project: session.projectKey, entityId: "e1")
        // parent, implied sibling, partner, child and the pivot event
        let relations = ["p1", "s1", "w1", "c1", "m1"]
        session.setQueryValue(key, value: CatalogPersonFamily(
            units: [], inputs: CatalogPageInputs(handles: Set(relations))
        ))
        for id in relations {
            #expect(named(session, CatalogWriteEffects(handles: [id])) == [key], "\(id)")
        }
        #expect(named(session, CatalogWriteEffects(handles: ["x9"])).isEmpty)
        #expect(named(session, CatalogWriteEffects.empty).isEmpty)
    }

    /// T-7 (AC-1.2, AC-2.1): the Timeline section follows its events and
    /// co-participants, a summary change of an event included.
    @Test func timelineFollowsItsEventsAndCoParticipants() {
        let session = makeSession()
        let key = CatalogQueryKey.personEvents(project: session.projectKey, entityId: "e1")
        session.setQueryValue(key, value: CatalogPersonTimeline(inputs: CatalogPageInputs(handles: ["ev1", "q1"])))

        #expect(named(session, CatalogWriteEffects(handles: ["q1"])) == [key])
        #expect(named(session, CatalogWriteEffects(summaryHandles: ["ev1"])) == [key])
        #expect(named(session, CatalogWriteEffects(handles: ["x9"])).isEmpty)
    }

    /// The detail for `id`, built from its own handle, graph "g1" and Source "src1".
    private func detailWithInputs(_ id: String) -> CatalogConclusionDetail {
        var built = catalogConclusionDetail(id)
        built.inputs = CatalogPageInputs(handles: [id], evidenceGraphs: ["g1"], sources: ["src1"])
        return built
    }

    /// T-8 (AC-1.3, AC-1.4, AC-2.2, AC-2.3): a Source's words reload the claims,
    /// record links and detail that show them; a Source's activity, and an edit
    /// inside another graph of the Source, do not.
    @Test func sourceWordsNotSourceActivityReloadThePage() async {
        let store = FakeStore()
        store.seededConclusionDetails = ["e1": detailWithInputs("e1")]
        let session = makeSession(store: store)
        let project = session.projectKey
        let claimsKey = CatalogQueryKey.personClaims(project: project, entityId: "e1")
        let linksKey = CatalogQueryKey.personRecordLinks(project: project, entityId: "e1")
        let detailKey = CatalogQueryKey.conclusionDetail(project: project, entityId: "e1")
        let inputs = CatalogPageInputs(evidenceGraphs: ["g1"], sources: ["src1"])
        session.setQueryValue(claimsKey, value: CatalogPersonClaims(groups: claims(onGraph: "g1"), inputs: inputs))
        session.setQueryValue(linksKey, value: CatalogPersonRecordLinks(inputs: inputs))
        session.setQueryValue(detailKey, value: detailWithInputs("e1"))
        let all: Set = [claimsKey, linksKey, detailKey]

        let words = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceRecords, ids: ["src1"])])
        #expect(named(session, words) == all)
        #expect(named(session, CatalogWriteEffects(evidenceGraphs: ["g1"])) == all)
        // A Subject, Observation, Citation or note edit in another graph of the Source.
        let elsewhere = CatalogWriteEffects(
            evidenceGraphs: ["g2"],
            reads: [CatalogWriteEffectsRead(read: .citations, ids: ["g2"])],
            sourceScopes: ["src1"]
        )
        #expect(named(session, elsewhere).isEmpty)
        #expect(named(session, CatalogWriteEffects(sourceScopes: ["src1"])).isEmpty)

        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil))
        await session.settleWrites()
        let handle: QueryHandle<CatalogConclusionDetail> = session.query(detailKey)
        var renamed = detailWithInputs("e1")
        renamed.memberCount = 2
        store.seededConclusionDetails = ["e1": renamed]
        session.apply(words)
        #expect(handle.isFetching)
        await session.settleWrites()
        #expect(handle.value == renamed)
        #expect(!handle.isStale)

        session.apply(location: .sectionRoot(.persons))
        session.apply(words)
        #expect(handle.isStale)
        #expect(!handle.isFetching)
        #expect(handle.value == renamed)
    }

    /// T-9 (AC-1.5, AC-1.7): a per-entity key always follows its own handle, and
    /// follows any handle, graph and Source until its first load lands.
    @Test func anEntityKeyFollowsItsOwnIdAndAnyIdUntilLoaded() {
        let session = makeSession()
        let project = session.projectKey
        let anyHandle = CatalogWriteEffects(handles: ["x9"])
        let anyGraph = CatalogWriteEffects(evidenceGraphs: ["g9"])
        let anySource = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceRecords, ids: ["s9"])])
        func check<Value: Sendable>(_ key: CatalogQueryKey, empty: Value) {
            // Still loading: its inputs are not known, so it follows any id.
            let _: QueryHandle<Value> = session.query(key)
            #expect((session.queryHandle(key) as QueryHandle<Value>?)?.value == nil)
            for effects in [anyHandle, anyGraph, anySource] {
                #expect(named(session, effects).contains(key), "\(key.kind) loading")
            }
            // Loaded with empty inputs: only its own handle.
            session.setQueryValue(key, value: empty)
            #expect(named(session, CatalogWriteEffects(handles: ["e1"])).contains(key), "\(key.kind) own id")
            for effects in [anyHandle, anyGraph, anySource] {
                #expect(!named(session, effects).contains(key), "\(key.kind) loaded")
            }
        }
        check(.conclusionDetail(project: project, entityId: "e1"), empty: catalogConclusionDetail("e1"))
        check(.personClaims(project: project, entityId: "e1"), empty: CatalogPersonClaims())
        check(.personFamily(project: project, entityId: "e1"), empty: CatalogPersonFamily(units: []))
        check(.personEvents(project: project, entityId: "e1"), empty: CatalogPersonTimeline())
        check(.personRecordLinks(project: project, entityId: "e1"), empty: CatalogPersonRecordLinks())
    }

    /// T-9 (AC-1.6): a visible Family reloads when a relative is written; a
    /// hidden one is marked stale and loads nothing.
    @Test func familyReloadsWhenVisibleAndStalesWhenHidden() async {
        let store = FakeStore()
        store.seededPersonFamilies = ["e1": CatalogPersonFamily(
            units: [], inputs: CatalogPageInputs(handles: ["e1", "w1"])
        )]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.personFamily(project: session.projectKey, entityId: "e1")
        session.apply(location: .conclusionDetail(.person, entityId: "e1", ref: "PER-e1", title: nil, pageSection: .family))
        await session.settleWrites()
        let handle: QueryHandle<CatalogPersonFamily> = session.query(key)
        #expect(handle.value?.units.isEmpty == true)

        let entity = CatalogCanonicalEntity(id: "w1", ref: "PER-w1", subjectTypeID: "t", label: "")
        let partner = CatalogFamilyUnit(
            kind: .partner,
            partners: [CatalogFamilyMember(
                person: CatalogPersonSummary(entity: entity, name: nil, nameValueCount: 0),
                link: CatalogFamilyLink(recorded: false, associationIDs: ["a1"], implied: [])
            )],
            children: []
        )
        store.seededPersonFamilies = ["e1": CatalogPersonFamily(
            units: [partner], inputs: CatalogPageInputs(handles: ["e1", "w1"])
        )]
        session.apply(CatalogWriteEffects(handles: ["w1"]))
        #expect(handle.isFetching)
        await session.settleWrites()
        #expect(handle.value?.units.count == 1)

        session.apply(location: .sectionRoot(.persons))
        session.apply(CatalogWriteEffects(handles: ["w1"]))
        #expect(handle.isStale)
        #expect(!handle.isFetching)
    }

    /// T-12 (AC-2.7): the Evidence graph keys declare the slots they follow, so a write reloads
    /// the graphs it names; the lists merge the rows it touches instead.
    @Test func effectSlotsRevalidateTheirKeys() {
        let session = makeSession()
        let project = session.projectKey
        let graph1 = CatalogQueryKey.evidenceGraph(project: project, graphId: "g1")
        let graph2 = CatalogQueryKey.evidenceGraph(project: project, graphId: "g2")
        session.setQueryValue(graph1, value: EvidenceGraphRows(graphId: "g1"))
        session.setQueryValue(graph2, value: EvidenceGraphRows(graphId: "g2"))
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .person), value: CatalogListRows<CatalogPersonSummary>())
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .event), value: CatalogListRows<CatalogEventSummary>())
        session.setQueryValue(CatalogQueryKey.conclusionList(project: project, kind: .place), value: CatalogListRows<CatalogPlaceSummary>())

        // The lists merge the touched rows (`.run`); only the graph is revalidated.
        let named = session.revalidatedKeys(for: CatalogWriteEffects(handles: ["e1"], evidenceGraphs: ["g1"]))
        #expect(named == [graph1])
        #expect(session.revalidatedKeys(for: CatalogWriteEffects(handleScopes: ["e1"])).isEmpty)
    }

    private func citation(_ id: String, artifactID: String) -> CatalogCitation {
        CatalogCitation(
            id: id, ref: "CIT-\(id)", artifactID: artifactID, locatorJSON: "{}", transcription: "",
            description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
    }

    /// Each read follows only what feeds it (D-27): with the graph on screen, a
    /// Subject create reloads the graph and nothing else, and an Observation
    /// create also reloads the citation counts, and neither reloads the Properties vocabulary.
    @Test func eachReadFollowsOnlyWhatFeedsIt() async throws {
        let store = FakeStore()
        seedStore(store)
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("g-1", sourceID: "s1", artifactIDs: ["a1"])]
        store.citationsByID["c1"] = citation("c1", artifactID: "a1")
        let session = makeSession(store: store)
        let project = session.projectKey
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph, title: "Alpha"
        ))
        let propertiesKey = CatalogQueryKey.propertiesWorkspace(project: project)
        let countsKey = CatalogQueryKey.citationCounts(project: project, graphId: "g-1")
        #expect(session.visibleKeys.contains(propertiesKey))
        #expect(session.visibleKeys.contains(countsKey))
        let properties: QueryHandle<PropertiesSnapshot> = session.query(propertiesKey)
        let counts: QueryHandle<[String: Int]> = session.query(countsKey)
        await waitForQuery(properties)
        await waitForQuery(counts)
        #expect(counts.value == ["a1": 1])

        store.citationsByID["c2"] = citation("c2", artifactID: "a1")
        session.apply(CatalogWriteEffects(evidenceGraphs: ["g-1"]))
        #expect(!properties.isFetching && !counts.isFetching)
        try? await Task.sleep(nanoseconds: 50_000_000)
        #expect(counts.value == ["a1": 1])

        session.apply(CatalogWriteEffects(
            evidenceGraphs: ["g-1"],
            reads: [CatalogWriteEffectsRead(read: .citations, ids: ["g-1"])],
            lists: [.propertyUsage]
        ))
        #expect(!properties.isFetching)
        #expect(await waitUntil { counts.value == ["a1": 2] })
    }

    /// T-7: a `citations` read for one graph reloads that graph's visible
    /// counts and leaves another graph's warmed counts alone. The fake counts every
    /// seeded Citation on its Artifact for any graph, so the reload shows in which
    /// graph the store was asked, not in the values.
    @Test func citationReadsRefreshOnlyTheirGraph() async throws {
        let store = FakeStore()
        seedStore(store)
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("g-1", sourceID: "s1", artifactIDs: ["a1"]),
            evidenceGraph("g-2", sourceID: "s1", artifactIDs: ["a2"]),
        ]
        store.citationsByID["c1"] = citation("c1", artifactID: "a1")
        store.citationsByID["c2"] = citation("c2", artifactID: "a2")
        let session = makeSession(store: store)
        let project = session.projectKey
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph, title: "Alpha"
        ))
        let first: QueryHandle<[String: Int]> = session.query(.citationCounts(project: project, graphId: "g-1"))
        let second: QueryHandle<[String: Int]> = session.query(.citationCounts(project: project, graphId: "g-2"))
        await waitForQuery(first)
        await waitForQuery(second)
        #expect(first.value == ["a1": 1, "a2": 1] && second.value == ["a1": 1, "a2": 1])
        let loaded = store.citationCountsGraphIDs
        #expect(loaded.filter { $0 == "g-1" }.count == 1 && loaded.filter { $0 == "g-2" }.count == 1)

        store.citationsByID["c3"] = citation("c3", artifactID: "a1")
        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .citations, ids: ["g-1"])]))

        await session.settleWrites()
        #expect(first.value == ["a1": 2, "a2": 1])
        #expect(store.citationCountsGraphIDs.filter { $0 == "g-1" }.count == 2)
        #expect(store.citationCountsGraphIDs.filter { $0 == "g-2" }.count == 1)
        #expect(second.value == ["a1": 1, "a2": 1])
    }

    /// T-8: the composer's location names its Artifact, so the Artifact's
    /// citations key is visible and `applyWrite` is `apply` alone; the key
    /// revalidates from the write's `citations` read, with no `query` after.
    @Test func composerWriteReloadsTheArtifactListItShows() async throws {
        let store = FakeStore()
        seedStore(store)
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("g-1", sourceID: "s1", artifactIDs: ["a1"])]
        store.citationsByID["c1"] = citation("c1", artifactID: "a1")
        let session = makeSession(store: store)
        let project = session.projectKey
        let key = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g-1", artifactId: "a1")
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "s1", graphId: "g-1", citationId: "c1", artifactId: "a1",
            sourceSurface: .citationComposer, title: "Alpha"
        ))
        #expect(session.visibleKeys.contains(key))
        let handle: QueryHandle<[CatalogListedCitation]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.value?.count == 1)
        let context = CitationComposerContext(
            store: store, session: session, userID: "u1", sourceID: "s1", graphID: "g-1"
        )
        context.artifactID = "a1"

        store.citationsByID["c2"] = citation("c2", artifactID: "a1")
        context.applyWrite(CatalogWriteEffects(
            evidenceGraphs: ["g-1"], reads: [CatalogWriteEffectsRead(read: .citations, ids: ["g-1"])]
        ))

        #expect(await waitUntil { handle.value?.count == 2 })
    }

    /// The Properties page's used-by counts are their own key: a write that
    /// reports `property_usage` marks it stale with no call while hidden
    /// (this test), and reloads it once while shown
    /// (`propertyUsageWhileShownReloadsTheUsedByKeyOnce`).
    @Test func propertyUsageReloadsTheUsedByKey() async {
        let store = FakeStore()
        seedStore(store)
        store.usedByByKind[.property] = ["prop-name": 2]
        let session = makeSession(store: store)
        let usedByKey = CatalogQueryKey.usedBy(project: session.projectKey, kind: .property)
        let counts: QueryHandle<[String: Int]> = session.query(usedByKey)
        await waitForQuery(counts)
        #expect(counts.value == ["prop-name": 2])

        // Hidden: marked stale, no call.
        store.usedByByKind[.property] = ["prop-name": 1]
        session.apply(CatalogWriteEffects(evidenceGraphs: ["g-1"], lists: [.propertyUsage]))
        await session.settleWrites()
        #expect(counts.isStale)
        #expect(store.getUsedByCalls == [.property])

        // Shown: reloads once.
        session.apply(location: .sectionRoot(.properties))
        let _: QueryHandle<[String: Int]> = session.query(usedByKey)
        await session.settleWrites()
        await waitForQuery(counts)
        #expect(counts.value == ["prop-name": 1])
        #expect(store.getUsedByCalls == [.property, .property])
    }

    @Test func propertyUsageWhileShownReloadsTheUsedByKeyOnce() async {
        let store = FakeStore()
        seedStore(store)
        store.usedByByKind[.property] = ["prop-name": 2]
        let session = makeSession(store: store)
        session.apply(location: .sectionRoot(.properties))
        let usedByKey = CatalogQueryKey.usedBy(project: session.projectKey, kind: .property)
        let counts: QueryHandle<[String: Int]> = session.query(usedByKey)
        let workspace: QueryHandle<PropertiesSnapshot> = session.query(
            .propertiesWorkspace(project: session.projectKey)
        )
        await waitForQuery(counts)
        await waitForQuery(workspace)
        #expect(counts.value == ["prop-name": 2])
        let workspaceCalls = store.script.calls(CoreMethod.getPropertiesWorkspace).count

        store.usedByByKind[.property] = ["prop-name": 1]
        session.apply(CatalogWriteEffects(evidenceGraphs: ["g-1"], lists: [.propertyUsage]))
        await session.settleWrites()
        await waitForQuery(counts)

        #expect(counts.value == ["prop-name": 1])
        #expect(store.getUsedByCalls == [.property, .property])
        #expect(store.script.calls(CoreMethod.getPropertiesWorkspace).count == workspaceCalls)
    }

    @Test func readyValueIgnoresStaleCache() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let handle = session.ensureQuery(key) { ["alpha"] }
        await waitForQuery(handle)
        session.invalidate(key)
        let ready: [String]? = await session.readyValue(key)
        #expect(ready == nil)
    }

    @Test func staleOlderLoadDoesNotOverwriteNewer() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let olderGate = Gate()
        let handle = session.ensureQuery(key) {
            await olderGate.waitForOpen()
            return ["old"]
        }
        session.invalidate(key)
        _ = session.ensureQuery(key) { ["new"] }
        await waitForQuery(handle)
        #expect(handle.value == ["new"])
        olderGate.open()
        await Task.yield()
        #expect(handle.value == ["new"])
        #expect(handle.isFetching == false)
    }

    @Test func setQueryValueWinsOverInFlightLoad() async {
        let session = makeSession()
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let gate = Gate()
        let stale = CatalogSource(
            id: "stale",
            ref: "SRC-S",
            sourceTypeID: "t",
            title: "Stale",
            description: ""
        )
        let patched = CatalogSource(
            id: "patched",
            ref: "SRC-P",
            sourceTypeID: "t",
            title: "Patched",
            description: ""
        )
        let handle = session.ensureQuery(key) {
            await gate.waitForOpen()
            return [stale]
        }
        session.setQueryValue(key, value: [patched])
        #expect(handle.value?.first?.id == "patched")
        gate.open()
        await Task.yield()
        #expect(handle.value?.first?.id != "stale")
    }

    @Test func setQueryValueRestartsInFlightLoad() async {
        let store = FakeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: "s1",
                ref: "SRC-1",
                sourceTypeID: "t",
                title: "Census",
                description: ""
            ),
        ]
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let gate = Gate()
        let handle = session.ensureQuery(key) {
            await gate.waitForOpen()
            return [CatalogSource]()
        }
        session.setQueryValue(
            key,
            value: [
                CatalogSource(
                    id: "patched",
                    ref: "SRC-P",
                    sourceTypeID: "t",
                    title: "Patched",
                    description: ""
                ),
            ]
        )
        #expect(handle.value?.first?.id == "patched")
        await waitForQuery(handle)
        #expect(handle.value?.first?.id == "s1")
    }

    /// T-15: a write's effects name the graphs whose progress to patch; the
    /// other graph of the same Source keeps its entry and is not fetched.
    @Test func applyGraphEffectsPatchProgressOnly() async {
        let store = FakeStore()
        seedStore(store)
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 12, observationCount: 48
        )
        store.graphProgressByGraph["g-2"] = EvidenceGraphProgress(
            graphId: "g-2", subjectCount: 4, observationCount: 0
        )
        let session = makeSession(store: store)
        let listKey = CatalogQueryKey.sourcesList(project: session.projectKey)
        let progressKey = CatalogQueryKey.evidenceGraphProgress(project: session.projectKey)
        let listHandle: QueryHandle<[CatalogSource]> = session.query(listKey)
        let progressHandle: QueryHandle<[String: EvidenceGraphProgress]> = session.query(progressKey)
        await waitForQuery(listHandle)
        await waitForQuery(progressHandle)
        #expect(progressHandle.value?["g-1"]?.subjectCount == 12)
        #expect(progressHandle.value?["g-2"]?.subjectCount == 4)
        let listCallsBefore = store.listEvidenceGraphProgressCalls
        let getCallsBefore = store.getEvidenceGraphProgressCalls
        let sourcesAtLoad = listHandle.value

        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 99, observationCount: 48
        )
        store.graphProgressByGraph["g-2"] = EvidenceGraphProgress(
            graphId: "g-2", subjectCount: 5, observationCount: 0
        )
        session.apply(CatalogWriteEffects(
            evidenceGraphs: ["g-2"], reads: [CatalogWriteEffectsRead(read: .evidenceGraphProgress, ids: ["g-2"])]
        ))
        var waited: UInt64 = 0
        while waited < 2_000_000_000 {
            if progressHandle.value?["g-2"]?.subjectCount == 5 { break }
            await Task.yield()
            try? await Task.sleep(nanoseconds: 10_000_000)
            waited += 10_000_000
        }
        #expect(progressHandle.value?["g-2"]?.subjectCount == 5)
        #expect(progressHandle.value?["g-1"]?.subjectCount == 12)
        #expect(listHandle.value == sourcesAtLoad)
        #expect(listHandle.isFetching == false)
        #expect(store.listEvidenceGraphProgressCalls == listCallsBefore)
        #expect(store.getEvidenceGraphProgressCalls == getCallsBefore + 1)
    }

    @Test func applyPromotedSubjectPatchesProgress() async {
        let store = FakeStore()
        seedStore(store)
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 2, observationCount: 1, filedCount: 0
        )
        let session = makeSession(store: store)
        let progressHandle: QueryHandle<[String: EvidenceGraphProgress]> = session.query(
            CatalogQueryKey.evidenceGraphProgress(project: session.projectKey)
        )
        await waitForQuery(progressHandle)
        #expect(progressHandle.value?["g-1"]?.filedCount == 0)
        let callsBefore = store.getEvidenceGraphProgressCalls

        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 2, observationCount: 1, filedCount: 2
        )
        session.apply(CatalogWriteEffects(
            evidenceGraphs: ["g-1"],
            reads: [CatalogWriteEffectsRead(read: .evidenceGraphProgress, ids: ["g-1"])]
        ))
        var waited: UInt64 = 0
        while waited < 2_000_000_000 {
            if progressHandle.value?["g-1"]?.filedCount == 2 { break }
            await Task.yield()
            try? await Task.sleep(nanoseconds: 10_000_000)
            waited += 10_000_000
        }
        #expect(store.getEvidenceGraphProgressCalls == callsBefore + 1)
        #expect(progressHandle.value?["g-1"]?.filedCount == 2)
    }

    @Test func applySourceEffectsDoesNotRefetchSourcesList() async {
        let store = FakeStore()
        seedStore(store)
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 1, observationCount: 1
        )
        let session = makeSession(store: store)
        let listHandle: QueryHandle<[CatalogSource]> = session.query(
            CatalogQueryKey.sourcesList(project: session.projectKey)
        )
        let progressHandle: QueryHandle<[String: EvidenceGraphProgress]> = session.query(
            CatalogQueryKey.evidenceGraphProgress(project: session.projectKey)
        )
        await waitForQuery(listHandle)
        await waitForQuery(progressHandle)
        let sourcesAtLoad = listHandle.value
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 1, observationCount: 2
        )
        session.apply(CatalogWriteEffects(
            evidenceGraphs: ["g-1"], reads: [CatalogWriteEffectsRead(read: .evidenceGraphProgress, ids: ["g-1"])]
        ))
        var waited: UInt64 = 0
        while waited < 2_000_000_000 {
            if progressHandle.value?["g-1"]?.observationCount == 2 { break }
            await Task.yield()
            try? await Task.sleep(nanoseconds: 10_000_000)
            waited += 10_000_000
        }
        #expect(progressHandle.value?["g-1"]?.observationCount == 2)
        #expect(listHandle.value == sourcesAtLoad)
        #expect(listHandle.isFetching == false)
    }

    @Test func graphCameraIsPerGraph() {
        let session = makeSession()
        let first = GraphCanvasCamera(
            magnification: 0.5,
            contentOffset: CGPoint(x: 120, y: 80)
        )
        session.setGraphCamera(first, for: "g-1")
        #expect(session.graphCamera(for: "g-1") == first)
        #expect(session.graphCamera(for: "g-2") == nil)

        let second = GraphCanvasCamera(
            magnification: 1.25,
            contentOffset: CGPoint(x: 10, y: 20)
        )
        session.setGraphCamera(second, for: "g-2")
        #expect(session.graphCamera(for: "g-1") == first)
        #expect(session.graphCamera(for: "g-2") == second)
        #expect(session.graphCamera(for: "g-1") != session.graphCamera(for: "g-2"))
    }

    /// The sidebar recounts once for effects that report `counts`, and for nothing else.
    @Test func countsListRecounts() async {
        let store = FakeStore()
        let session = makeSession(store: store)
        let propertiesKey = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        session.setQueryValue(propertiesKey, value: PropertiesSnapshot.empty)
        let propertiesCalls = store.script.calls(CoreMethod.getPropertiesWorkspace).count
        var calls = 0
        session.onNavCountsMoved = { calls += 1 }
        session.apply(CatalogWriteEffects(lists: [.counts]))
        await session.settleWrites()
        #expect(calls == 1)
        #expect(store.script.calls(CoreMethod.getPropertiesWorkspace).count == propertiesCalls)
        let handle: QueryHandle<PropertiesSnapshot>? = session.queryHandle(propertiesKey)
        #expect(handle?.isStale == false)

        session.apply(CatalogWriteEffects(lists: [.propertyVocabulary]))
        session.apply(.empty, .wroteSourcePage(sourceId: "s1", writes: []))
        session.apply(CatalogWriteEffects(sourceScopes: ["s1"], activity: CatalogActivity(revision: 1)))
        await session.settleWrites()
        #expect(calls == 1)
    }

    /// T-10: a key marked stale while hidden keeps its value but is not settled
    /// until it reloads.
    @Test func staleKeyIsNotSettled() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)
        #expect(handle.isSettled)

        session.invalidate(key)
        #expect(handle.isStale)
        #expect(!handle.isSettled)
        #expect(handle.status == .ready)
        #expect(!handle.isFetching)

        let again: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(again)
        #expect(!handle.isStale)
        #expect(handle.isSettled)
    }

    /// T-11: a whole-value write makes a stale key current; a partial patch does not.
    @Test func setQueryValueClearsStaleAndPatchKeepsIt() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let key = CatalogQueryKey.sourcesList(project: session.projectKey)
        let handle: QueryHandle<[CatalogSource]> = session.query(key)
        await waitForQuery(handle)
        session.invalidate(key)
        #expect(handle.isStale)

        let result = session.patchCached(key, as: [CatalogSource].self) { rows in
            rows[0].title = "Patched"
            return true
        }
        #expect(result == .applied)
        #expect(handle.isStale)

        session.setQueryValue(key, value: handle.value ?? [])
        #expect(!handle.isStale)
    }

    /// T-18 (a): a key marked stale while its first load is in flight restarts
    /// that load when it is queried, instead of keeping an answer that may be older.
    @Test func staleKeyQueriedDuringLoadReloads() async {
        let store = FakeStore()
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("g1", sourceID: "s1")]
        store.listEvidenceGraphsHold.isOn = true
        let session = makeSession(store: store)
        let key = session.evidenceGraphsKey
        let handle: QueryHandle<[CatalogEvidenceGraph]> = session.query(key)
        await store.listEvidenceGraphsHold.untilSuspended(1)

        session.apply(
            CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .evidenceGraphs, ids: ["s9"])])
        )
        #expect(handle.isStale)
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("g2", sourceID: "s1")]
        let _: QueryHandle<[CatalogEvidenceGraph]> = session.query(key)
        await store.listEvidenceGraphsHold.untilSuspended(2)
        store.listEvidenceGraphsHold.isOn = false
        store.listEvidenceGraphsHold.release()
        store.listEvidenceGraphsHold.release()
        await session.settleWrites()
        #expect(handle.isSettled)
        #expect(!handle.isStale)
        #expect(handle.value?.map(\.id) == ["g2"])
    }

    /// T-18 (b): a patch that finds the key's first load in flight restarts the load.
    @Test func patchDuringFirstLoadFallsBack() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: .sectionRoot(.sources))
        let handle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: session.projectKey)
        )
        #expect(handle?.value == nil)

        session.apply(CatalogWriteEffects(
            sourceScopes: ["s1"], activity: CatalogActivity(revision: 5, at: "2026-01-01T00:00:00Z")
        ))
        await session.settleWrites()
        #expect(await waitUntil { store.listSourcesCalls == 2 })
        #expect(handle?.value?.first?.id == "s1")
    }

    /// T-8: a write with no activity moves no last-updated cell, and does not restart a first load.
    @Test func lastUpdatedMovesNothingWithoutActivity() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        session.apply(location: .sectionRoot(.sources))
        let handle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: session.projectKey)
        )
        #expect(handle?.value == nil)

        session.apply(CatalogWriteEffects(sourceScopes: ["s1"]))
        await session.settleWrites()
        #expect(store.listSourcesCalls == 1)
        #expect(handle?.value?.first?.id == "s1")
    }

    /// A Source delete evicts its hidden page, and a Source type delete its hidden suggestions.
    @Test func sourceDeleteEvictsItsHiddenPage() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let s1 = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let s2 = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s2")
        let h1: QueryHandle<CatalogSourceWorkspace> = session.query(s1)
        let h2: QueryHandle<CatalogSourceWorkspace> = session.query(s2)
        await waitForQuery(h1)
        await waitForQuery(h2)
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .source, ids: ["s1"])]))
        let gone: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(s1)
        let kept: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(s2)
        #expect(gone == nil)
        #expect(kept != nil)
        #expect(kept?.isStale == false)

        let suggestions = CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        let sh: QueryHandle<[CatalogTypeSuggestion]> = session.query(suggestions)
        await waitForQuery(sh)
        session.apply(CatalogWriteEffects(deleted: [CatalogWriteEffectsDeleted(entity: .sourceType, ids: ["t1"])]))
        let goneSuggestions: QueryHandle<[CatalogTypeSuggestion]>? = session.queryHandle(suggestions)
        #expect(goneSuggestions == nil)

        let graph1 = CatalogQueryKey.evidenceGraph(project: project, graphId: "g1")
        session.setQueryValue(graph1, value: EvidenceGraphRows(graphId: "g1"))
        session.apply(CatalogWriteEffects(deleted: [
            CatalogWriteEffectsDeleted(entity: .source, ids: ["s2"]),
            CatalogWriteEffectsDeleted(entity: .evidenceGraph, ids: ["g1"]),
        ]))
        let goneGraph: QueryHandle<EvidenceGraphRows>? = session.queryHandle(graph1)
        #expect(goneGraph == nil)
    }

    /// T-8: a created Source's `source_holdings` applied while the visible list's first load is in
    /// flight restarts that load, and the row is held once.
    @Test func holdingsDuringFirstLoadRestartsTheLoad() async {
        let store = FakeStore()
        seedStore(store)
        let row = CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Deed", description: "")
        store.sourcesByProject[projectDir]?.append(row)
        let session = makeSession(store: store)
        session.apply(location: .sectionRoot(.sources))

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s2"])]))
        await session.settleWrites()
        #expect(await waitUntil { store.listSourcesCalls == 2 })
        let handle: QueryHandle<[CatalogSource]>? = session.queryHandle(
            CatalogQueryKey.sourcesList(project: session.projectKey)
        )
        #expect(handle?.value?.filter { $0.id == "s2" }.count == 1)
    }

    /// T-15: a hidden graph key goes stale on a write that names it and
    /// reloads when its canvas is shown again.
    @Test func hiddenGraphReloadsOnlyWhenRevisited() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        let graphLocation = { (graphId: String) in
            WorkspaceLocation(section: .sources, sourceId: "s1", graphId: graphId, sourceSurface: .graph)
        }
        session.apply(location: graphLocation("G"))
        await session.settleWrites()
        session.apply(location: graphLocation("H"))
        await session.settleWrites()
        let graphG: QueryHandle<EvidenceGraphRows>? = session.queryHandle(.evidenceGraph(project: project, graphId: "G"))
        #expect(graphG?.isSettled == true)
        let before = store.listSubjectsGraphIDs

        session.apply(CatalogWriteEffects(evidenceGraphs: ["G", "H"]))
        await session.settleWrites()
        #expect(Array(store.listSubjectsGraphIDs.dropFirst(before.count)) == ["H"])
        #expect(graphG?.isStale == true)

        session.apply(location: graphLocation("G"))
        await session.settleWrites()
        #expect(Array(store.listSubjectsGraphIDs.dropFirst(before.count)) == ["H", "G"])
        #expect(graphG?.isStale == false)
    }

    /// D-6: a titles re-read starts only for the graph the write concerns; the other warmed graph
    /// is never fetching.
    @Test func aPartReReadSkipsKeysItDoesNotConcern() async {
        let store = FakeStore()
        seedStore(store)
        let session = makeSession(store: store)
        let project = session.projectKey
        for graph in ["g-1", "g-2"] {
            let _: QueryHandle<EvidenceGraphRows> = session.query(.evidenceGraph(project: project, graphId: graph))
        }
        await session.settleWrites()
        let first: QueryHandle<EvidenceGraphRows>? = session.queryHandle(.evidenceGraph(project: project, graphId: "g-1"))
        let second: QueryHandle<EvidenceGraphRows>? = session.queryHandle(.evidenceGraph(project: project, graphId: "g-2"))
        let before = store.script.calls(CoreMethod.listSubjectMemberships).count

        session.apply(
            CatalogWriteEffects(evidenceGraphs: ["g-1"], patchedEvidenceGraphs: ["g-1"]),
            .wroteEvidenceGraph(graphId: "g-1", writes: [])
        )
        #expect(first?.isFetching == true)
        #expect(second?.isFetching == false)
        await session.settleWrites()
        let asked = store.script.calls(CoreMethod.listSubjectMemberships).dropFirst(before).map { $0.arguments(as: String.self) }
        #expect(Array(asked) == ["g-1"])
    }

    /// T-17: a hidden Source page goes stale on a write and reloads when shown again.
    @Test func hiddenSourcePageReloadsOnlyWhenRevisited() async {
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
        let callsBefore = store.getSourceWorkspaceCalls

        session.apply(CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s1"])]))
        await session.settleWrites()
        #expect(store.getSourceWorkspaceCalls == callsBefore)
        #expect(page?.isStale == true)

        session.apply(location: .sourcePage(sourceId: "s1"))
        await session.settleWrites()
        #expect(store.getSourceWorkspaceCalls == callsBefore + 1)
        #expect(page?.isStale == false)
    }

    /// T-7b: a failed progress re-read reloads the whole map.
    @Test func progressReReadFailureReloadsTheMap() async {
        struct Boom: Error {}
        let store = FakeStore()
        seedStore(store)
        store.graphProgressByGraph["g-1"] = EvidenceGraphProgress(
            graphId: "g-1", subjectCount: 1, observationCount: 1
        )
        let session = makeSession(store: store)
        let progressHandle: QueryHandle<[String: EvidenceGraphProgress]> = session.query(
            CatalogQueryKey.evidenceGraphProgress(project: session.projectKey)
        )
        await waitForQuery(progressHandle)
        let listCalls = store.listEvidenceGraphProgressCalls

        store.getEvidenceGraphProgressError = Boom()
        session.apply(CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .evidenceGraphProgress, ids: ["g-1"])]
        ))
        await session.settleWrites()
        #expect(store.listEvidenceGraphProgressCalls == listCalls + 1)
        #expect(!progressHandle.isFetching)
    }

    // MARK: Graph list re-reads (S14-11)

    private func graphRead(_ sourceIDs: String...) -> CatalogWriteEffects {
        CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .evidenceGraphs, ids: sourceIDs)])
    }

    /// A session whose graph list holds `rows` (set without a load) and whose
    /// place shows it when `visible`.
    private func graphListSession(
        store: FakeStore,
        rows: [CatalogEvidenceGraph],
        visible: Bool
    ) -> (WorkspaceSession, QueryHandle<[CatalogEvidenceGraph]>) {
        let session = makeSession(store: store)
        session.setQueryValue(session.evidenceGraphsKey, value: rows)
        if visible {
            session.apply(location: .sourcePage(sourceId: "S"))
        }
        let handle: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        return (session, handle)
    }

    /// T-6: a graph write names one Source, so only that Source's graphs are
    /// asked for and merged; the other Source's rows are untouched.
    @Test func graphListMergesOneSourcesReRead() async {
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [
                evidenceGraph("s-default", sourceID: "S", name: "Default"),
                evidenceGraph("s-jones", sourceID: "S", name: "Jones"),
                evidenceGraph("t-default", sourceID: "T", name: "Default"),
            ],
            visible: true
        )
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("s-default", sourceID: "S", name: "Default"),
            evidenceGraph("s-jones", sourceID: "S", name: "Jones", artifactIDs: ["page2"]),
            evidenceGraph("s-smith", sourceID: "S", name: "Smith"),
            evidenceGraph("t-default", sourceID: "T", name: "Default", artifactIDs: ["other"]),
        ]
        session.apply(graphRead("S"))
        #expect(handle.isFetching)
        await session.settleWrites()
        #expect(!handle.isFetching)
        #expect(store.listEvidenceGraphsSourceIDs == ["S"])
        #expect(session.evidenceGraphs(sourceID: "S")?.map(\.id) == ["s-default", "s-jones", "s-smith"])
        #expect(session.evidenceGraph(id: "s-jones")?.artifactIDs == ["page2"])
        #expect(session.evidenceGraphs(sourceID: "T") == [evidenceGraph("t-default", sourceID: "T", name: "Default")])
    }

    /// F-1: a merged re-read of one Source splices the index; it does not
    /// rebuild the maps of every other Source.
    @Test func graphListMergeSplicesTheIndex() async {
        let store = FakeStore()
        let (session, _) = graphListSession(
            store: store,
            rows: [
                evidenceGraph("s-default", sourceID: "S", name: "Default"),
                evidenceGraph("s-jones", sourceID: "S", name: "Jones"),
                evidenceGraph("t-default", sourceID: "T", name: "Default", artifactIDs: ["t-page"]),
            ],
            visible: true
        )
        #expect(session.evidenceGraph(id: "s-jones") != nil)
        let builds = session.derivedBuildCount(.evidenceGraphIndex)
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("s-default", sourceID: "S", name: "Default"),
            evidenceGraph("s-smith", sourceID: "S", name: "Smith", artifactIDs: ["s-page"]),
            evidenceGraph("s-wyatt", sourceID: "S", name: "Wyatt"),
            evidenceGraph("t-default", sourceID: "T", name: "Default", artifactIDs: ["t-page"]),
        ]
        session.apply(graphRead("S"))
        await session.settleWrites()
        #expect(session.evidenceGraphs(sourceID: "S")?.map(\.id) == ["s-default", "s-smith", "s-wyatt"])
        #expect(session.evidenceGraph(id: "s-smith") != nil)
        #expect(session.evidenceGraph(id: "s-jones") == nil)
        #expect(session.evidenceGraphs(sourceID: "T")?.map(\.id) == ["t-default"])
        #expect(session.artifactIDsInNoGraph(sourceID: "T", artifactIDs: ["t-page", "x"]) == ["x"])
        #expect(session.artifactIDsInNoGraph(sourceID: "S", artifactIDs: ["s-page", "x"]) == ["x"])
        #expect(session.derivedBuildCount(.evidenceGraphIndex) == builds)
    }

    /// T-7 (a): while the re-read waits the list reads as refetching, and a
    /// waiter on `readyValue` gets the merged rows.
    @Test func graphListPartialReReadSetsFetching() async {
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [evidenceGraph("s-default", sourceID: "S", name: "Default")],
            visible: true
        )
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("s-default", sourceID: "S", name: "Default"),
            evidenceGraph("s-new", sourceID: "S", name: "New"),
        ]
        store.listEvidenceGraphsHold.isOn = true
        session.apply(graphRead("S"))
        await store.listEvidenceGraphsHold.untilSuspended(1)
        #expect(handle.isFetching)
        if case .unknown = session.evidenceGraphPresence(id: "s-new") {} else {
            Issue.record("expected .unknown while the re-read runs")
        }
        #expect(session.artifactIDsInNoGraph(sourceID: "S", artifactIDs: ["a"]) == nil)

        let returned = Flag()
        let waiter = Task { @MainActor in
            let rows: [CatalogEvidenceGraph]? = await session.readyValue(session.evidenceGraphsKey)
            returned.isSet = true
            return rows
        }
        await Task.yield()
        #expect(!returned.isSet)
        store.listEvidenceGraphsHold.release()
        let rows = await waiter.value
        #expect(rows?.map(\.id) == ["s-default", "s-new"])
        #expect(!handle.isFetching)
    }

    /// T-7 (b): a failed re-read reloads the whole list through the key's policy.
    @Test func graphListPartialReReadFailureReloadsTheList() async {
        struct Boom: Error {}
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [evidenceGraph("s-default", sourceID: "S", name: "Default")],
            visible: true
        )
        store.listEvidenceGraphsError = Boom()
        session.apply(graphRead("S"))
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs.count == 2)
        #expect(store.listEvidenceGraphsSourceIDs.first == .some("S"))
        #expect(store.listEvidenceGraphsSourceIDs.last == .some(nil))
        #expect(handle.status == .error)
        #expect(handle.value?.map(\.id) == ["s-default"])
        #expect(!handle.isFetching)
    }

    /// T-7 (c): a visible list whose first load is in flight restarts that load
    /// instead of re-reading one Source.
    @Test func graphListFirstLoadInFlightRestartsWhenVisible() async {
        let store = FakeStore()
        store.listEvidenceGraphsHold.isOn = true
        let session = makeSession(store: store)
        session.apply(location: .sourcePage(sourceId: "S"))
        await store.listEvidenceGraphsHold.untilSuspended(1)

        session.apply(graphRead("S"))
        await store.listEvidenceGraphsHold.untilSuspended(2)
        store.listEvidenceGraphsHold.isOn = false
        store.listEvidenceGraphsHold.release()
        store.listEvidenceGraphsHold.release()
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs == [nil, nil])
    }

    /// T-7 (d): the same with the list hidden: no new call, and the list is
    /// stale once the first load lands.
    @Test func graphListFirstLoadInFlightGoesStaleWhenHidden() async {
        let store = FakeStore()
        store.listEvidenceGraphsHold.isOn = true
        let session = makeSession(store: store)
        let handle: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        await store.listEvidenceGraphsHold.untilSuspended(1)

        session.apply(graphRead("S"))
        #expect(handle.isStale)
        store.listEvidenceGraphsHold.isOn = false
        store.listEvidenceGraphsHold.release()
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs == [nil])
        #expect(handle.isStale)
        #expect(!handle.isSettled)
    }

    /// T-7 (e): overlapping re-reads of two Sources keep `isFetching` true
    /// until the last one ends, and both merge.
    @Test func overlappingGraphReReadsKeepFetchingUntilTheLastEnds() async {
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [
                evidenceGraph("s-default", sourceID: "S", name: "Default"),
                evidenceGraph("t-default", sourceID: "T", name: "Default"),
            ],
            visible: true
        )
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("s-default", sourceID: "S", name: "Default"),
            evidenceGraph("s-new", sourceID: "S", name: "New"),
            evidenceGraph("t-default", sourceID: "T", name: "Default"),
            evidenceGraph("t-new", sourceID: "T", name: "New"),
        ]
        store.listEvidenceGraphsHold.isOn = true
        session.apply(graphRead("S"))
        session.apply(graphRead("T"))
        await store.listEvidenceGraphsHold.untilSuspended(2)

        store.listEvidenceGraphsHold.release()
        #expect(await waitUntil { handle.value?.count == 3 })
        #expect(handle.isFetching)
        store.listEvidenceGraphsHold.release()
        await session.settleWrites()
        #expect(!handle.isFetching)
        #expect(session.evidenceGraphs(sourceID: "S")?.map(\.id) == ["s-default", "s-new"])
        #expect(session.evidenceGraphs(sourceID: "T")?.map(\.id) == ["t-default", "t-new"])
    }

    /// AC-1.9: a hidden graph list merges the read's Source too: it re-reads it, is not stale,
    /// and a `query` starts no load.
    @Test func hiddenGraphListMergesOnRead() async {
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [evidenceGraph("s-default", sourceID: "S", name: "Default")],
            visible: false
        )
        store.evidenceGraphsByProject[projectDir] = [
            evidenceGraph("s-default", sourceID: "S", name: "Default"),
            evidenceGraph("s-new", sourceID: "S", name: "New"),
        ]
        session.apply(graphRead("S"))
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs == ["S"])
        #expect(handle.value?.map(\.id) == ["s-default", "s-new"])
        #expect(!handle.isStale)

        let again: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        #expect(!again.isFetching)
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs == ["S"])
    }

    /// T-13: deleting a Source drops its graphs through the same re-read.
    @Test func deletedSourceDropsItsGraphs() async {
        let store = FakeStore()
        let (session, handle) = graphListSession(
            store: store,
            rows: [
                evidenceGraph("s-default", sourceID: "S", name: "Default"),
                evidenceGraph("t-default", sourceID: "T", name: "Default"),
            ],
            visible: true
        )
        store.evidenceGraphsByProject[projectDir] = [evidenceGraph("t-default", sourceID: "T", name: "Default")]
        session.apply(
            CatalogWriteEffects(
                evidenceGraphs: ["s-default"],
                reads: [CatalogWriteEffectsRead(read: .evidenceGraphs, ids: ["S"])],
                lists: [.counts],
                deleted: [CatalogWriteEffectsDeleted(entity: .source, ids: ["S"])]
            )
        )
        await session.settleWrites()
        #expect(store.listEvidenceGraphsSourceIDs == ["S"])
        #expect(handle.value?.map(\.id) == ["t-default"])
        #expect(session.evidenceGraphs(sourceID: "S")?.isEmpty == true)
    }
}

private struct RenderBoom: LocalizedError {
    var errorDescription: String? { "render boom" }
}

@Suite(.serialized)
@MainActor
struct ProvenanceSheetSessionTests {
    private let projectKey = ProjectKey(projectDir: "/tmp/provenance-sheet-session.provenencia")

    private static let request = CatalogProvenanceRequest.fields([CatalogProvenancePair(ownerID: "P", propertyID: "p-name")])

    private func makeKey() -> CatalogQueryKey { .provenanceSheet(project: projectKey, request: Self.request) }

    private func makeStore() -> FakeStore {
        let store = FakeStore()
        store.provenanceRecordsReplies = [Self.request: CatalogProvenanceSheetRead(citations: ["a": renderedCitation("a")])]
        return store
    }

    /// T-3 (D-3, AC-1.3).
    @Test func releaseDropsTheKey() async {
        let store = makeStore()
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let key = makeKey()
        let first: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await waitForQuery(first)
        session.release(key)
        #expect((session.queryHandle(key) as QueryHandle<CatalogProvenanceSheetRead>?) == nil)
        let second: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await waitForQuery(second)
        #expect(store.script.calls(CoreMethod.getProvenanceRecords).count == 2)
        #expect(second !== first)
    }

    @Test func releaseDuringALoadNeverLandsOnTheNewHandle() async {
        let store = makeStore()
        store.provenanceRecordsReplies = [Self.request: CatalogProvenanceSheetRead(citations: ["a": renderedCitation("a", full: "released")])]
        let hold = store.script.hold(CoreMethod.getProvenanceRecords)
        hold.isOn = true
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let key = makeKey()
        let first: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await hold.untilSuspended(1)
        session.release(key)
        let second: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await hold.untilSuspended(2)
        // The released load answers first, with its own reply; the new load answers after, with another.
        // A call holds the catalog session as it reads its reply, which is how the test sees it answer.
        store.heldCatalogProjectDir = nil
        hold.release()
        while store.heldCatalogProjectDir == nil { await Task.yield() }
        store.provenanceRecordsReplies = [Self.request: CatalogProvenanceSheetRead(citations: ["a": renderedCitation("a", full: "current")])]
        hold.isOn = false
        hold.release()
        await waitForQuery(second)
        #expect(store.script.calls(CoreMethod.getProvenanceRecords).count == 2)
        #expect(second.value?.citations["a"]?.full.plain == "current")
        #expect(second.revision == 1)
        #expect(first.value == nil)
    }

    /// T-6 (AC-2.1, AC-2.5): the host reads the session from its environment, asks for its row's records on
    /// `.task`, and holds the read.
    @Test(.hostedWindows) func hostReadsTheRowsRecordsOnTask() async throws {
        let store = FakeStore()
        let name = ReconciledValueDisplayTests.mergedName
        let row = ReconciledValueRowModel(field: name, locale: Locale(identifier: "en_US"))
        let request = try #require(row.provenanceRequest(entityID: "P"))
        #expect(request == .fields([CatalogProvenancePair(ownerID: "P", propertyID: name.propertyID)]))
        store.provenanceRecordsReplies = [request: CatalogProvenanceSheetRead(
            owners: ReconciledValueDisplayTests.readOf(name, entity: "P"),
            citations: ["cit-census": renderedCitation("cit-census")]
        )]
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let (_, host) = hostInBorderlessWindow(
            ProvenanceSheetHost(row: row, request: request, columns: PVProvenanceColumns(), idPrefix: "host", open: { _, _ in })
                .environment(session),
            windowSize: CGSize(width: 900, height: 600)
        )
        host.layoutSubtreeIfNeeded()

        var waited = 0
        while store.script.calls(CoreMethod.getProvenanceRecords).isEmpty, waited < 300 {
            try await Task.sleep(for: .milliseconds(10))
            waited += 1
        }
        #expect(store.script.calls(CoreMethod.getProvenanceRecords).map { $0.arguments(as: CatalogProvenanceRequest.self) } == [request])
        let key = CatalogQueryKey.provenanceSheet(project: projectKey, request: request)
        let handle = try #require(session.queryHandle(key) as QueryHandle<CatalogProvenanceSheetRead>?)
        await waitForQuery(handle)
        #expect(handle.value?.owners.count == 1 && handle.value?.citations.count == 1)
    }

    @Test func releaseLeavesAKeyAPlaceShows() {
        let session = WorkspaceSession(projectKey: projectKey, store: makeStore())
        session.apply(location: .sectionRoot(.sources))
        let key = CatalogQueryKey.sourcesList(project: projectKey)
        #expect(session.visibleKeys.contains(key))
        let before: QueryHandle<[CatalogSource]>? = session.queryHandle(key)
        session.release(key)
        let after: QueryHandle<[CatalogSource]>? = session.queryHandle(key)
        #expect(before != nil && after === before)
    }

    /// T-9 (D-4, D-6, AC-4.1, AC-4.2).
    @Test func provenanceSheetLoadStates() async {
        let store = makeStore()
        let hold = store.script.hold(CoreMethod.getProvenanceRecords)
        hold.isOn = true
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let key = makeKey()
        let handle: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        #expect(handle.read.formLoadState == .loading)
        await hold.untilSuspended(1)
        hold.isOn = false
        hold.release()
        await waitForQuery(handle)
        #expect(handle.read.formLoadState == .ready)

        let failing = makeStore()
        failing.script.fail(CoreMethod.getProvenanceRecords, with: RenderBoom())
        let other = WorkspaceSession(projectKey: projectKey, store: failing)
        let failed: QueryHandle<CatalogProvenanceSheetRead> = other.query(key)
        await waitForQuery(failed)
        #expect(failed.read.formLoadState == .failed(L10n.Errors.message(for: RenderBoom())))
    }

    /// T-10 (AC-4.3).
    @Test func provenanceSheetReadAgainAfterFailure() async {
        let store = makeStore()
        store.script.fail(CoreMethod.getProvenanceRecords, with: RenderBoom())
        let session = WorkspaceSession(projectKey: projectKey, store: store)
        let key = makeKey()
        let failed: QueryHandle<CatalogProvenanceSheetRead> = session.query(key)
        await waitForQuery(failed)
        #expect(failed.read.isFailed)
        store.script.fail(CoreMethod.getProvenanceRecords, with: nil)
        let again: QueryHandle<CatalogProvenanceSheetRead> = session.reread(key)
        await waitForQuery(again)
        #expect(again.value?.citations["a"] != nil)
    }
}

/// A flag a test task sets once it returns.
@MainActor
private final class Flag {
    var isSet = false
}

/// One-shot gate so concurrent loaders block until tests observe stale data.
@MainActor
private final class Gate {
    private var continuations: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false

    func waitForOpen() async {
        if isOpen { return }
        await withCheckedContinuation { continuation in
            if isOpen {
                continuation.resume()
            } else {
                continuations.append(continuation)
            }
        }
    }

    func open() {
        isOpen = true
        for continuation in continuations {
            continuation.resume()
        }
        continuations.removeAll()
    }
}

/// The `entityIDs` of each `listConclusionSummaries` call for `kind`, in order (nil: the whole read).
private func listCalls(_ store: FakeStore, _ kind: EvidencePrimaryKind) -> [[String]?] {
    store.script.calls(CoreMethod.listConclusionSummaries).map { $0.arguments(as: ListCall.self) }
        .filter { $0.kind == kind }.map(\.ids)
}

/// The arguments `FakeStore.listConclusionSummaries` records for a call.
private typealias ListCall = (kind: EvidencePrimaryKind, ids: [String]?)
