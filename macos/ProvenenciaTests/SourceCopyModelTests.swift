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
        await model.boardTask?.value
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

    /// Credibility starts checked; Artifacts are opt-in and start unchecked.
    @Test func credibilityOnArtifactsOffWhenLoaded() async {
        let (model, _) = await loaded(makeStore())
        #expect(model.credibilityAvailable)
        #expect(model.choices.includeCredibility)
        #expect(model.artifactIDsToCopy.isEmpty)
        #expect(model.excludedArtifactIDs == ["a1", "a2"])
        #expect(model.loadState == .ready)
        #expect(!model.isDirty)
    }

    /// The checklist's All row and a single row set the opt-in set through `excludedArtifactIDs`.
    @Test func checkingArtifactsOptsThemIn() async {
        let (model, _) = await loaded(makeStore())
        model.excludedArtifactIDs = []
        #expect(model.artifactIDsToCopy == ["a1", "a2"])
        #expect(model.isDirty)
        model.excludedArtifactIDs = ["a1"]
        #expect(model.artifactIDsToCopy == ["a2"])
        #expect(model.choices.includedArtifactIDs == ["a2"])
    }

    @Test func artifactsLeftUncheckedAreNotCopied() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        let copy = await model.copy().row
        let id = copy?.id ?? ""
        #expect((store.artifactsBySource[id] ?? []).isEmpty)
    }

    /// T-14 (AC-2.2): Copy Source reports `source_holdings` for the copy, and its row arrives in the
    /// cached Sources list by that one by-id read; the list is not read whole.
    @Test func copyInsertsTheReturnedRow() async {
        let store = makeStore()
        let (model, session) = await loaded(store)
        store.nextSourceID = "s-copy"
        store.nextWriteEffects = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s-copy"])])
        let listKey = CatalogQueryKey.sourcesList(project: session.projectKey)
        let list: QueryHandle<[CatalogSource]> = session.query(listKey)
        await waitForQuery(list)
        let callsBefore = store.listSourcesCalls

        let copy = await model.copy().row
        await session.settleWrites()

        #expect(list.value?.count == 2)
        #expect(list.value?.last == copy)
        #expect(store.listSourcesByIDCalls == [["s-copy"]])
        #expect(store.listSourcesCalls == callsBefore)
    }

    @Test func copyAllCreatesCopyAndReturnsIt() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        model.excludedArtifactIDs = []
        let copy = await model.copy().row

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
        let copy = await model.copy().row

        let sent = try #require(store.copySourceCalls.last).fields
        #expect(sent.date?.startYear == 1882)
        #expect(sent.description == "District 13")
        #expect(!sent.isPrivate)
        #expect(sent.title == "Copy of Obit")
        #expect(copy?.isPublic == true)
        #expect(copy?.description == "District 13")

        model.choices.draft.date = .empty()
        _ = await model.copy().row
        #expect(store.copySourceCalls.last?.fields.date == nil)
    }

    /// T-6: Swift sends the mark it read; the engine settles it against the date.
    @Test func copySendsTheHeldMark() async throws {
        let marked = original(date: fourthOfJuly1881, dateMark: .supplied)
        let store = makeStore(original: marked)
        let (model, _) = await loaded(store, original: marked)
        model.choices.draft.date = .empty()
        _ = await model.copy().row

        let sent = try #require(store.copySourceCalls.last).fields
        #expect(sent.dateMark == .supplied)
        #expect(sent.date == nil)
    }

    /// A Copy of an unknown original opens with the box ticked and sends no date, with the mark.
    @Test func copyKeepsUnknownDate() async throws {
        var marked = original(dateMark: .unknown)
        marked.dateDisplayText = "n.d."
        let store = makeStore(original: marked)
        let (model, _) = await loaded(store, original: marked)
        #expect(model.choices.draft.dateMark == .unknown)
        _ = await model.copy().row

        let sent = try #require(store.copySourceCalls.last).fields
        #expect(sent.dateMark == .unknown)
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
        #expect(await model.copy().isFailed)
        #expect(model.scroll.request != opened)

        let afterRefusal = model.scroll.request
        store.copySourceError = nil
        model.choices.draft.title = " "
        #expect(await model.copy().isFailed)
        #expect(model.scroll.request == afterRefusal)
    }

    @Test func uncheckedPartsAreNotCopied() async {
        let store = makeStore()
        let (model, _) = await loaded(store)
        model.choices.includeCredibility = false
        model.choices.includedArtifactIDs = ["a1"]
        let copy = await model.copy().row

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
        let before = model.choices
        let copy = await model.copy()
        #expect(copy.isFailed)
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
        let copy = await model.copy().row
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
        store.nextSourceID = "s-copy"
        store.nextWriteEffects = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s-copy"])])

        let copy = await model.copy().row
        await session.settleWrites()
        // The list is not on screen after a copy from the Source page: the re-read of the
        // copy's row merges it in, and the next open of the list shows it (AC-2.3).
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
        #expect(copy.isFailed)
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
        _ = await model.copy().row
        #expect(await waitUntil { counts.sources == 2 })
    }

    // MARK: The metadata board

    private let publication = catalogMetadataField("publication", label: "Published in")
    private let page = catalogMetadataField("page", label: "Page")
    private let column = catalogMetadataField("column", label: "Column")
    private let author = catalogMetadataField("author", label: "Author")
    private let edition = catalogMetadataField("edition", label: "Edition")

    /// The engine's board for the original under its own type: Published in, Page, Column.
    private var newspaperRows: [CatalogMetadataEntry] {
        [
            catalogMetadataEntry(publication, "Medicine Hat News", suggested: true, order: 0),
            catalogMetadataEntry(page, "3", suggested: true, order: 1),
            catalogMetadataEntry(column, "2", order: 2),
        ]
    }

    /// The same values under Book: Page carries the draft's "7", Column is gone, Author is suggested.
    private var bookRows: [CatalogMetadataEntry] {
        [
            catalogMetadataEntry(publication, "Medicine Hat News", suggested: true, order: 0),
            catalogMetadataEntry(page, "7", suggested: true, order: 1),
            catalogMetadataEntry(author, suggested: true, order: 2),
        ]
    }

    private func boardKey(_ typeID: String) -> String { "new:s1:\(typeID)/source" }

    private func boardStore() -> FakeStore {
        let store = makeStore()
        store.fieldsByProject[projectDir] = [publication, page, column, author, edition]
        store.draftMetadataBoardEntries[boardKey("t1")] = newspaperRows
        store.draftMetadataBoardEntries[boardKey("t2")] = bookRows
        return store
    }

    private func setPage(_ model: SourceCopyModel, _ text: String) async throws {
        let board = try #require(model.board)
        board.beginEdit(fieldID: "page")
        board.drafts["page"] = text
        await board.save(fieldID: "page")
    }

    /// T-10: the sheet opens the original's board through the one annotator.
    @Test func opensTheOriginalsBoard() async throws {
        let store = boardStore()
        let (model, _) = makeModel(store: store)
        await model.boardTask?.value

        #expect(store.draftMetadataBoardCalls.count == 1)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.level == .source)
        #expect(call.newSource == CatalogNewSource(sourceTypeID: "t1", seedSourceID: "s1", date: nil, dateMark: nil))
        #expect(call.metadata == nil)
        #expect(call.parents.isEmpty && call.owner == nil)
        #expect(model.board?.entries == newspaperRows)
        if case .ready = model.phase {} else { Issue.record("phase \(model.phase), want ready") }

        let failing = boardStore()
        failing.script.fail(CoreMethod.listMetadataFields, with: catalogMetadataRefusal())
        let (failed, _) = makeModel(store: failing)
        await failed.boardTask?.value
        if case .failed = failed.phase {} else { Issue.record("phase \(failed.phase), want failed") }

        // Read again after the fields list failed warms the list again.
        failing.script.fail(CoreMethod.listMetadataFields, with: nil)
        failed.readBoardAgain()
        await failed.boardTask?.value
        #expect(failed.boardLoadState == .ready)
    }

    /// T-11: loading and failure show in the board's place and block Copy; Read again reads again.
    @Test func boardLoadingAndFailureBlockCopy() async throws {
        let held = boardStore()
        held.draftMetadataBoardHold.isOn = true
        let (opening, _) = makeModel(store: held)
        await held.draftMetadataBoardHold.untilSuspended(1)
        #expect(opening.boardLoadState == .loading)
        #expect(!opening.canCopy)
        held.draftMetadataBoardHold.isOn = false
        held.draftMetadataBoardHold.release()
        await opening.boardTask?.value

        let store = boardStore()
        store.draftMetadataBoardError = catalogMetadataRefusal()
        let (model, _) = await loaded(store)
        #expect(model.boardLoadState == .failed(L10n.string(L10n.Sources.copySourceMetadataLoadErrorMessage)))
        #expect(!model.canCopy)
        store.draftMetadataBoardError = nil
        model.readBoardAgain()
        await model.boardTask?.value
        #expect(model.boardLoadState == .ready)
        #expect(model.canCopy)

        // The read after a type change fails: the board is kept, and Read again reads with the new type.
        try await setPage(model, "7")
        store.draftMetadataBoardError = catalogMetadataRefusal()
        model.choices.draft.sourceTypeID = "t2"
        await model.rereadTask?.value
        #expect(model.boardLoadState == .failed(L10n.string(L10n.Sources.copySourceMetadataLoadErrorMessage)))
        #expect(model.board?.entries.first { $0.field.id == "page" }?.valueText == "7")
        #expect(!model.canCopy)

        // With no Read again, an edit's re-read copies requirements only.
        store.draftMetadataBoardError = nil
        try await setPage(model, "8")
        #expect(model.board?.entries.map(\.field.id) == ["publication", "page", "column"])
        try await setPage(model, "7")

        model.readBoardAgain()
        await model.rereadTask?.value
        #expect(model.boardLoadState == .ready)
        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.newSource?.sourceTypeID == "t2")
        #expect(call.metadata?.values.contains { $0.fieldID == "page" && $0.valueText == "7" } == true)
        #expect(model.board?.entries.map(\.field.id) == ["publication", "page", "author"])
    }

    /// T-12: a type change reads the board again with the board's draft.
    @Test func typeChangeReadsTheBoardAgain() async throws {
        let store = boardStore()
        let (model, _) = await loaded(store)
        try await setPage(model, "7")

        store.draftMetadataBoardHold.isOn = true
        model.choices.draft.sourceTypeID = "t2"
        await store.draftMetadataBoardHold.untilSuspended(1)
        #expect(model.isReadingBoard)
        #expect(!model.canCopy)
        store.draftMetadataBoardHold.isOn = false
        store.draftMetadataBoardHold.release()
        await model.rereadTask?.value

        let call = try #require(store.draftMetadataBoardCalls.last)
        #expect(call.newSource?.sourceTypeID == "t2")
        #expect(call.metadata?.values.contains { $0.fieldID == "page" && $0.valueText == "7" } == true)
        #expect(!model.isReadingBoard)
        #expect(model.board?.entries == bookRows)

        // A value saved while the type changes: the rows still land and the read ends.
        let racingStore = boardStore()
        let (racing, _) = await loaded(racingStore)
        let board = try #require(racing.board)
        racingStore.draftMetadataBoardHold.isOn = true
        board.beginEdit(fieldID: "column")
        board.drafts["column"] = "5"
        let saving = Task { await board.save(fieldID: "column") }
        await racingStore.draftMetadataBoardHold.untilSuspended(1)
        racing.choices.draft.sourceTypeID = "t2"
        await racingStore.draftMetadataBoardHold.untilSuspended(2)
        racingStore.draftMetadataBoardHold.isOn = false
        // The save's read returns first and is stale; it re-reads the rows it is owed, which land.
        racingStore.draftMetadataBoardHold.release()
        await saving.value
        racingStore.draftMetadataBoardHold.release()
        await racing.rereadTask?.value
        #expect(!racing.isReadingBoard)
        #expect(racing.boardLoadState == .ready)
        #expect(racing.board?.entries == bookRows)

        // A type change during the opening read: only the second read builds the board.
        let opening = boardStore()
        opening.draftMetadataBoardHold.isOn = true
        let (model2, _) = makeModel(store: opening)
        await opening.draftMetadataBoardHold.untilSuspended(1)
        model2.choices.draft.sourceTypeID = "t2"
        await opening.draftMetadataBoardHold.untilSuspended(2)
        opening.draftMetadataBoardHold.isOn = false
        opening.draftMetadataBoardHold.release()
        opening.draftMetadataBoardHold.release()
        await model2.boardTask?.value
        #expect(model2.board?.entries == bookRows)
        #expect(opening.draftMetadataBoardCalls.compactMap(\.newSource?.sourceTypeID).sorted() == ["t1", "t2"])
        #expect(model2.board?.hasUnsavedChanges == false)
        _ = await model2.copy().row
        #expect(opening.copySourceCalls.last?.metadata == nil)
    }

    /// T-13: two type changes before the first read returns show only the last one's rows.
    @Test func twoTypeChangesKeepTheLast() async throws {
        let store = boardStore()
        store.draftMetadataBoardEntries[boardKey("t3")] = [catalogMetadataEntry(edition, suggested: true)]
        let (model, _) = await loaded(store)
        store.draftMetadataBoardHold.isOn = true
        model.choices.draft.sourceTypeID = "t2"
        let first = model.rereadTask
        await store.draftMetadataBoardHold.untilSuspended(1)
        model.choices.draft.sourceTypeID = "t3"
        await store.draftMetadataBoardHold.untilSuspended(2)
        store.draftMetadataBoardHold.isOn = false
        store.draftMetadataBoardHold.release()
        store.draftMetadataBoardHold.release()
        await first?.value
        await model.rereadTask?.value
        #expect(model.board?.entries.map(\.field.id) == ["edition"])
        #expect(!model.isReadingBoard)
    }

    /// T-14: Copy sends the board's draft, none when nothing changed.
    @Test func copySendsTheBoardsDraft() async throws {
        let store = boardStore()
        let (model, _) = await loaded(store)
        _ = await model.copy().row
        #expect(store.copySourceCalls.last?.metadata == nil)

        try await setPage(model, "7")
        _ = await model.copy().row
        let sent = try #require(store.copySourceCalls.last?.metadata)
        #expect(sent.values.first { $0.fieldID == "page" }?.valueText == "7")

        let board = try #require(model.board)
        for id in ["publication", "page", "column"] { _ = await board.clear(fieldID: id) }
        _ = await model.copy().row
        let cleared = try #require(store.copySourceCalls.last?.metadata)
        #expect(cleared.values.isEmpty)
    }

    /// T-15: text typed and not confirmed stops the copy.
    @Test func unconfirmedTextStopsCopy() async throws {
        let store = boardStore()
        let (model, _) = await loaded(store)
        model.board?.setTyped(true, fieldID: "page")
        let copy = await model.copy()
        #expect(copy.isFailed)
        #expect(store.copySourceCalls.isEmpty)
        #expect(model.copyError == L10n.string(L10n.Sources.metadataFinishOpenField))
    }

    /// T-16: a value the engine refuses opens its row with the error; no Callout.
    @Test func refusedValueOpensItsRow() async throws {
        let store = boardStore()
        let (model, _) = await loaded(store)
        try await setPage(model, "7")
        store.copySourceError = catalogMetadataRefusal(params: ["page"])
        let copy = await model.copy()
        #expect(copy.isFailed)
        #expect(model.copyError == nil)
        #expect(model.board?.editingFieldID == "page")
    }

    /// T-17: a board edit is a change to discard; putting it back is not.
    @Test func boardEditIsDirty() async throws {
        let (model, _) = await loaded(boardStore())
        #expect(!model.isDirty)
        try await setPage(model, "7")
        #expect(model.isDirty)
        try await setPage(model, "3")
        #expect(!model.isDirty)
    }
}
