import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct SourceCopyModelTests {
    private let projectDir = "/tmp/source-copy.provenencia"
    private let userID = "00000000-0000-7000-8000-000000000001"

    private func field(_ id: String, _ label: String) -> CatalogMetadataField {
        CatalogMetadataField(
            id: id, key: id, origin: "provenencia", label: label, dataType: "text", description: ""
        )
    }

    private func original(
        date: CatalogDateValueInput? = nil,
        isPublic: Bool = true,
        dateMark: CatalogValueMark? = nil
    ) -> CatalogSource {
        var source = CatalogSource(
            id: "s1", ref: "SRC-AAAAA", sourceTypeID: "t1", title: "Obit",
            description: "From the Herald", date: date
        )
        source.isPublic = isPublic
        source.dateMark = dateMark
        return source
    }

    private let fourthOfJuly1881 = CatalogDateValueInput(kind: "point", startYear: 1881, startMonth: 7, startDay: 4)

    /// Fixture: `s1` with a description, two metadata values, a credibility
    /// grade and two Artifacts (one unlabeled).
    private func makeStore(
        original: CatalogSource? = nil,
        metadata: Bool = true,
        credibility: Bool = true,
        artifacts: Bool = true
    ) -> FakeStore {
        let store = FakeStore()
        let src = original ?? self.original()
        store.sourcesByProject[projectDir] = [src]
        store.sourceTypesByProject[projectDir] = [
            CatalogSourceType(
                id: "t1", key: "obituary", origin: "provenencia", label: "Obituary", description: ""
            ),
        ]
        if metadata {
            store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [
                catalogMetadataEntry(field("f1", "Publication"), "Herald"),
                catalogMetadataEntry(field("f2", "Page"), "5", order: 1),
            ]
        }
        if credibility {
            store.credibilityBySource["s1"] = CatalogCredibilityAssessment(
                id: "c1", sourceID: "s1", gradeID: "g1", gradeKey: "high_trust",
                gradeLabel: "High trust", argument: "Signed"
            )
        }
        if artifacts {
            store.artifactsBySource["s1"] = [
                catalogArtifact("a1", label: "Front page"),
                catalogArtifact("a2", label: ""),
            ]
        }
        return store
    }

    private func makeModel(
        store: FakeStore,
        original: CatalogSource? = nil
    ) -> (SourceCopyModel, WorkspaceSession) {
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        let model = SourceCopyModel(
            original: original ?? self.original(),
            session: session,
            userID: userID,
            store: store
        )
        return (model, session)
    }

    private func workspaceKey(_ session: WorkspaceSession, _ id: String = "s1") -> CatalogQueryKey {
        .sourceWorkspace(project: session.projectKey, sourceId: id)
    }

    private func loaded(
        _ store: FakeStore,
        original: CatalogSource? = nil
    ) async -> (SourceCopyModel, WorkspaceSession) {
        let (model, session) = makeModel(store: store, original: original)
        let id = original?.id ?? "s1"
        let handle: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey(session, id))
        await waitForQuery(handle)
        return (model, session)
    }

    @Test func prefillsTitleAndType() {
        let (model, _) = makeModel(store: makeStore())
        #expect(model.choices.draft.title == "Copy of Obit")
        #expect(model.choices.draft.sourceTypeID == "t1")
        #expect(model.loadState == .loading)
        #expect(!model.canCopy)
        #expect(!model.isDirty)
    }

    /// T-3: the fields hold the original's values before its parts load.
    @Test func prefillsFromTheOriginal() {
        let dated = original(date: fourthOfJuly1881, isPublic: false, dateMark: .supplied)
        let (model, _) = makeModel(store: makeStore(original: dated), original: dated)
        let draft = model.choices.draft
        #expect(model.loadState == .loading)
        #expect(draft.description == "From the Herald")
        #expect(draft.date.value == fourthOfJuly1881)
        #expect(draft.isPrivate)
        #expect(draft.dateMark == .supplied)
        #expect(!model.isDirty)
    }

    @Test func allPartsOnWhenLoaded() async {
        let (model, _) = await loaded(makeStore())
        #expect(model.metadataAvailable)
        #expect(model.credibilityAvailable)
        #expect(model.choices.includeMetadata)
        #expect(model.choices.includeCredibility)
        #expect(model.artifactIDsToCopy == ["a1", "a2"])
        #expect(model.loadState == .ready)
    }

    /// T-8: Copy Source puts the returned row into the cached Sources list; it does not reload it.
    @Test func copyInsertsTheReturnedRow() async {
        let store = makeStore()
        let (model, session) = await loaded(store)
        let listKey = CatalogQueryKey.sourcesList(project: session.projectKey)
        let list: QueryHandle<[CatalogSource]> = session.query(listKey)
        await waitForQuery(list)
        let callsBefore = store.listSourcesCalls

        let copy = await model.copy()
        await session.settleWrites()

        #expect(list.value?.count == 2)
        #expect(list.value?.last == copy)
        #expect(store.listSourcesCalls == callsBefore)
    }

    @Test func copyAllCreatesCopyAndReturnsIt() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        let copy = await model.copy()

        #expect(copy?.title == "Copy of Obit")
        #expect(copy?.sourceTypeID == "t1")
        #expect(store.sourcesByProject[projectDir]?.count == 2)
        let id = copy?.id ?? ""
        #expect(copy?.description == "From the Herald")
        #expect(store.metadataByOwner[MetadataOwner(level: .source, id: id)]?.count == 2)
        #expect(store.credibilityBySource[id] != nil)
        #expect(store.artifactsBySource[id]?.map(\.label) == ["Front page", ""])
        #expect(store.metadataByOwner[MetadataOwner(level: .source, id: "s1")]?.count == 2)
        #expect(store.artifactsBySource["s1"]?.count == 2)
        #expect(model.copyError == nil)
    }

    /// T-4: the copy takes what the sheet shows.
    @Test func copySendsTheSheetsValues() async throws {
        let dated = original(date: fourthOfJuly1881, isPublic: false)
        let store = makeStore(original: dated)
        let (model, _) = await loaded(store, original: dated)
        model.choices.draft.date.startYear = 1882
        model.choices.draft.description = "District 13"
        model.choices.draft.isPrivate = false
        let copy = await model.copy()

        let sent = try #require(store.copySourceCalls.last)
        #expect(sent.date?.startYear == 1882)
        #expect(sent.description == "District 13")
        #expect(!sent.isPrivate)
        #expect(sent.title == "Copy of Obit")
        #expect(copy?.isPublic == true)
        #expect(copy?.description == "District 13")

        model.choices.draft.date = .empty()
        _ = await model.copy()
        #expect(store.copySourceCalls.last?.date == nil)
    }

    /// T-6: Swift sends the mark it read; the engine settles it against the date.
    @Test func copySendsTheHeldMark() async throws {
        let marked = original(date: fourthOfJuly1881, dateMark: .supplied)
        let store = makeStore(original: marked)
        let (model, _) = await loaded(store, original: marked)
        model.choices.draft.date = .empty()
        _ = await model.copy()

        let sent = try #require(store.copySourceCalls.last)
        #expect(sent.dateMark == .supplied)
        #expect(sent.date == nil)
    }

    @Test func unparsedDateBlocksCopy() async {
        let (model, _) = await loaded(makeStore())
        #expect(model.canCopy)
        model.choices.draft.date.startYear = 1880
        model.choices.draft.date.startDay = 32
        #expect(!model.canCopy)
    }

    /// T-7: a refusal shown at the top scrolls there; a field's own error does not.
    @Test func refusedCopyScrollsToTop() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        let opened = model.scroll.request
        struct Boom: Error {}
        store.copySourceError = Boom()
        #expect(await model.copy() == nil)
        #expect(model.scroll.request != opened)

        let afterRefusal = model.scroll.request
        store.copySourceError = nil
        model.choices.draft.title = " "
        #expect(await model.copy() == nil)
        #expect(model.scroll.request == afterRefusal)
    }

    @Test func uncheckedPartsAreNotCopied() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        model.choices.includeCredibility = false
        model.choices.excludedArtifactIDs = ["a2"]
        let copy = await model.copy()

        let id = copy?.id ?? ""
        #expect(store.credibilityBySource[id] == nil)
        #expect(store.artifactsBySource[id]?.map(\.label) == ["Front page"])
    }

    @Test func copyFailureKeepsChoices() async {
        let missing = CatalogSource(
            id: "s9", ref: "SRC-ZZZZZ", sourceTypeID: "t1", title: "Gone", description: ""
        )
        let store = makeStore()
        let (model, _) = await loaded(store, original: missing)
        model.choices.includeMetadata = false
        let before = model.choices
        let copy = await model.copy()

        #expect(copy == nil)
        #expect(model.copyError != nil)
        #expect(model.choices.hasSameChoices(as: before))
        #expect(!model.isSaving)
    }

    @Test func absentPartsAreUnavailableAndNotSent() async {
        var bare = original()
        bare.description = ""
        let store = makeStore(original: bare, metadata: false, credibility: false, artifacts: false)
        let (model, _) = await loaded(store, original: bare)

        #expect(!model.credibilityAvailable)
        #expect(model.artifactIDsToCopy.isEmpty)
        let copy = await model.copy()
        let id = copy?.id ?? ""
        #expect(copy?.date == nil)
        #expect(copy?.description == "")
        #expect(store.credibilityBySource[id] == nil)
        #expect((store.artifactsBySource[id] ?? []).isEmpty)
    }

    @Test func copyRefreshesSourcesList() async {
        let store = makeStore()
        let (model, session) = await loaded(store)
        let list: QueryHandle<[CatalogSource]> = session.query(.sourcesList(project: session.projectKey))
        await waitForQuery(list)
        #expect(list.value?.count == 1)

        let copy = await model.copy()
        // The list is not on screen after a copy from the Source page: the
        // mutation marks it stale and the next open of the list reloads it.
        let reopened: QueryHandle<[CatalogSource]> = session.query(.sourcesList(project: session.projectKey))
        await waitForQuery(reopened)
        #expect(reopened.value?.contains { $0.id == copy?.id } == true)
    }

    @Test func validationBlocksCopy() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        model.choices.draft.title = " "
        #expect(!model.canCopy)
        let copy = await model.copy()
        #expect(copy == nil)
        #expect(model.titleError != nil)
        #expect(store.sourcesByProject[projectDir]?.count == 1)
    }

    /// T-5: dirty compares what is sent.
    @Test func dirtyComparesWhatIsSent() async {
        let dated = original(date: fourthOfJuly1881)
        let (model, _) = await loaded(makeStore(original: dated), original: dated)
        #expect(!model.isDirty)
        model.choices.draft.date.showAdvanced = true
        #expect(!model.isDirty)
        model.choices.draft.description += " "
        #expect(!model.isDirty)
        model.choices.draft.date.startYear = 1882
        #expect(model.isDirty)
        model.choices.draft.date.startYear = 1881
        #expect(!model.isDirty)
        model.choices.includeCredibility = false
        #expect(model.isDirty)
        model.choices.includeCredibility = true
        model.choices.includeMetadata = false
        #expect(model.isDirty)
        model.choices.includeMetadata = true
        #expect(!model.isDirty)
        model.choices.draft.isPrivate = true
        #expect(model.isDirty)
    }

    /// A kind or zone with no date in it is no date: not a change.
    @Test func dateKindWithNoYearIsNotDirty() async {
        let (model, _) = await loaded(makeStore())
        model.choices.draft.date.kind = "range"
        #expect(!model.isDirty)
    }

    @Test func readAgainReloadsWorkspace() async {
        let store = makeStore()
        let (model, session) = await loaded(store)
        let calls = store.getSourceWorkspaceCalls
        model.reloadWorkspace()
        let handle: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey(session))
        await waitForQuery(handle)
        #expect(store.getSourceWorkspaceCalls == calls + 1)
        #expect(model.loadState == .ready)
    }

    @Test func loadStatePrecedence() async {
        let (model, _) = makeModel(store: makeStore())
        #expect(model.loadState == .loading)
        let (loadedModel, _) = await loaded(makeStore())
        #expect(loadedModel.loadState == .ready)
    }

    @Test func copyRecountsThroughSession() async {
        let store = makeStore()
        let (model, session) = await loaded(store)
        store.nextWriteEffects = CatalogWriteEffects(lists: [.counts])
        let counts = CatalogCounts(projectDir: projectDir, store: store, toasts: PVToastList())
        session.onNavCountsMoved = { await counts.refreshAll() }
        _ = await model.copy()
        #expect(await waitUntil { counts.sources == 2 })
    }
}
