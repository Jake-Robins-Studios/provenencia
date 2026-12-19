import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct MetadataModelTests {
    private let projectDir = "/tmp/fields.provenencia"
    private let userID = "00000000-0000-7000-8000-000000000001"

    private func seededField(id: String = "1", label: String = "Author", unknownText: String = "") -> CatalogMetadataField {
        CatalogMetadataField(
            id: id, key: "author", origin: "provenencia", label: label, dataType: "text",
            description: "Seeded.", unknownText: unknownText
        )
    }

    private func userField(id: String = "2", label: String = "Grandma's album code", usedBy: Int = 0) -> CatalogMetadataField {
        CatalogMetadataField(id: id, key: FieldSlug.kebab(label), origin: "user", label: label, dataType: "text", description: "Pencil code.", usedBy: usedBy)
    }

    private func pluginField(id: String = "3", label: String = "Memorial id") -> CatalogMetadataField {
        CatalogMetadataField(id: id, key: "memorial-id", origin: "plugin:findagrave", label: label, dataType: "text", description: "From the plugin.")
    }

    private func makeModel(
        store: FakeStore = FakeStore(),
        fields: [CatalogMetadataField] = []
    ) -> (MetadataModel, WorkspaceSession) {
        store.fieldsByProject[projectDir] = fields
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        // The Metadata page is on screen, so its fields list is a visible key: a write reloads it.
        session.apply(location: .sectionRoot(.metadata))
        let model = MetadataModel(
            session: session,
            userID: userID,
            store: store
        )
        return (model, session)
    }

    private func warm(_ model: MetadataModel, session: WorkspaceSession) async {
        model.warmFieldsQuery()
        await settle(session)
    }

    /// Waits out the fields list's reload.
    private func settle(_ session: WorkspaceSession) async {
        guard let fieldsHandle: QueryHandle<[CatalogMetadataField]> = session.queryHandle(
            MetadataModel.fieldsListKey(for: session)
        ) else { return }
        await waitForQuery(fieldsHandle)
        #expect(fieldsHandle.isSettled)
    }

    /// T-10 (AC-2.6, D-11): a metadata fields list that did not load is the page's Empty state.
    @Test func aFailedFieldsReadIsUnloaded() async {
        struct FieldsFailed: Error {}
        let store = FakeStore()
        store.script.fail(CoreMethod.listMetadataFields, with: FieldsFailed())
        let (model, session) = makeModel(store: store, fields: [seededField()])
        model.warmFieldsQuery()
        await session.settleWrites()
        #expect(model.unloadedLists == [.metadataFields])
        #expect(model.fields.isEmpty)
    }

    @Test func loadPopulatesFields() async {
        let (model, session) = makeModel(fields: [seededField(), userField()])
        await warm(model, session: session)
        #expect(model.fields.count == 2)
        #expect(model.fields.seededCount == 1)
        #expect(model.fields.userCount == 1)
        #expect(model.fields.pluginCount == 0)
    }

    @Test func sortTogglesLabelDirection() async {
        let (model, session) = makeModel(fields: [
            seededField(id: "1", label: "Zebra"),
            userField(id: "2", label: "Album"),
        ])
        await warm(model, session: session)
        #expect(model.visibleFields.map(\.id) == ["2", "1"])
        model.toggleLabelSort()
        #expect(model.visibleFields.map(\.id) == ["1", "2"])
    }

    @Test func selectedFieldLockedForPluginOriginOnly() async {
        let plugin = CatalogMetadataField(
            id: "3", key: "memorial-id", origin: "plugin:findagrave",
            label: "Memorial id", dataType: "text", description: ""
        )
        let (model, session) = makeModel(fields: [seededField(), userField(), plugin])
        await warm(model, session: session)
        model.select("1")
        #expect(!model.isSelectedFieldLocked)
        model.select("2")
        #expect(!model.isSelectedFieldLocked)
        model.select("3")
        #expect(model.isSelectedFieldLocked)
    }

    @Test func submitEditUpdatesSeededFieldButKeepsKeyAndOrigin() async {
        let (model, session) = makeModel(fields: [seededField()])
        await warm(model, session: session)
        model.select("1")
        #expect(!model.isSelectedFieldLocked)
        model.form.label = "Author renamed"
        model.form.description = "Updated starter."
        await model.submit()
        #expect(model.draft.error == nil)
        #expect(model.fields.first?.label == "Author renamed")
        #expect(model.fields.first?.key == "author")
        #expect(model.fields.first?.origin == "provenencia")
        #expect(session.toasts.cards == [ToastCard(
            .success,
            L10n.string(L10n.Metadata.toastUpdatedTitle),
            L10n.Metadata.toastUpdatedBody(label: "Author renamed", key: "author")
        )])
    }

    @Test func seededAndUserFieldsAreEditedTheSameWay() async {
        let (model, session) = makeModel(fields: [seededField(), userField()])
        await warm(model, session: session)

        for id in ["1", "2"] {
            model.select(id)
            #expect(model.mode == .editing(id: id))
            #expect(!model.isSelectedFieldLocked)
            #expect(!model.isDirty)

            model.form.label = "Renamed \(id)"
            #expect(model.isDirty)
            #expect(model.canSubmit)
        }
    }

    @Test func pluginFieldsAreTheOnlyReadOnlyOnes() async {
        let (model, session) = makeModel(fields: [pluginField()])
        await warm(model, session: session)
        model.select("3")

        #expect(model.mode == .viewing(id: "3"))
        #expect(model.isSelectedFieldLocked)
        #expect(!model.canSubmit)
    }

    @Test func openAddSeedsBlankDraftAndClearsSelection() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        model.openAdd()
        #expect(model.selectedField == nil)
        #expect(model.form == .blank)
    }

    @Test func cancelAddResumesPriorSelection() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        model.openAdd()
        model.cancelAdd()
        #expect(model.selectedField?.id == "2")
    }

    @Test func submitAddCreatesFieldAndMintsKeyFromLabel() async {
        let (model, session) = makeModel(fields: [])
        await warm(model, session: session)
        model.openAdd()
        model.form.label = "Grandma's album code"
        let location = await model.submit()
        #expect(model.draft.error == nil)
        #expect(model.fields.count == 1)
        #expect(model.fields.first?.key == "grandmas-album-code")
        #expect(model.fields.first?.origin == "user")
        #expect(session.toasts.cards == [ToastCard(
            .success,
            L10n.string(L10n.Metadata.toastAddedTitle),
            L10n.Metadata.toastAddedBody(label: "Grandma's album code", key: "grandmas-album-code")
        )])
        #expect(model.selectedField?.key == "grandmas-album-code")
        #expect(location?.section == .metadata)
        #expect(location?.fieldId == model.fields.first?.id)
        #expect(location?.title == "Grandma's album code")
    }

    @Test func submitAddWithBlankLabelSetsFormError() async {
        let (model, session) = makeModel(fields: [])
        await warm(model, session: session)
        model.openAdd()
        await model.submit()
        #expect(model.draft.error != nil)
        #expect(model.fields.isEmpty)
    }

    @Test func submitAddWithUnslugifiableLabelSetsFormError() async {
        let (model, session) = makeModel(fields: [])
        await warm(model, session: session)
        model.openAdd()
        model.form.label = "..."
        await model.submit()
        #expect(model.draft.error != nil)
        #expect(model.fields.isEmpty)
    }

    @Test func submitAddWithCollidingSlugSetsFormError() async {
        // "Album code" and "Album  Code!" both slug to "album-code".
        let (model, session) = makeModel(fields: [userField(id: "2", label: "Album code")])
        await warm(model, session: session)
        model.openAdd()
        model.form.label = "Album  Code!"
        await model.submit()
        #expect(model.draft.error == L10n.Errors.metadataDuplicateKey(key: "album-code"))
        #expect(model.fields.count == 1)
    }

    @Test func submitEditUpdatesFieldButKeepsKey() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        model.form.label = "Grandma's photo album code"
        model.form.description = "Updated."
        await model.submit()
        #expect(model.draft.error == nil)
        #expect(model.fields.first?.label == "Grandma's photo album code")
        #expect(model.fields.first?.key == "grandmas-album-code")
        #expect(session.toasts.cards == [ToastCard(
            .success,
            L10n.string(L10n.Metadata.toastUpdatedTitle),
            L10n.Metadata.toastUpdatedBody(label: "Grandma's photo album code", key: "grandmas-album-code")
        )])
    }

    /// T-8 (AC-1.2), T-10 (AC-1.3): a field relabel reports `source_vocabulary` and `field_boards`;
    /// the Metadata list reloads, every type's hidden suggestions are marked stale and reload when
    /// next read (S15-48 D-7), and the visited Source page follows `field_boards`: the page whose
    /// board holds the field goes stale, another does not.
    @Test func renamingAFieldReloadsItsDependents() async throws {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [userField()])
        store.suggestionsByType = ["t1": [CatalogTypeSuggestion(field: userField(), sortOrder: 0)]]
        let project = session.projectKey
        let suggestionsKey = CatalogQueryKey.typeSuggestions(project: project, typeId: "t1")
        let suggestions: QueryHandle<[CatalogTypeSuggestion]> = session.query(suggestionsKey)
        await waitForQuery(suggestions)
        store.sourcesByProject[session.projectKey.projectDir] = [
            CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
            CatalogSource(id: "s2", ref: "SRC-2", sourceTypeID: "t1", title: "Beta", description: ""),
        ]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [catalogMetadataEntry(userField())]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s2")] = [
            catalogMetadataEntry(catalogMetadataField("9", label: "Other", key: "other")),
        ]
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s1")
        let otherKey = CatalogQueryKey.sourceWorkspace(project: project, sourceId: "s2")
        let page: QueryHandle<CatalogSourceWorkspace> = session.query(workspaceKey)
        let other: QueryHandle<CatalogSourceWorkspace> = session.query(otherKey)
        await waitForQuery(page)
        await waitForQuery(other)
        await warm(model, session: session)

        // The engine restates every suggestion that embeds the field.
        store.suggestionsByType = ["t1": [
            CatalogTypeSuggestion(field: userField(label: "Book"), sortOrder: 0),
        ]]
        store.nextWriteEffects = CatalogWriteEffects(
            reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["2"])], lists: [.sourceVocabulary]
        )
        model.select("2")
        model.form.label = "Book"
        await model.submit()
        await settle(session)
        await session.settleWrites()

        #expect(model.fields.first?.label == "Book")
        let hidden: QueryHandle<[CatalogTypeSuggestion]> = try #require(session.queryHandle(suggestionsKey))
        #expect(hidden.isStale)
        let reloaded: QueryHandle<[CatalogTypeSuggestion]> = session.query(suggestionsKey)
        await waitForQuery(reloaded)
        #expect(reloaded.value?.first?.field.label == "Book")
        #expect(page.isStale)
        #expect(!other.isStale)
    }

    /// S18-09 T-3 (AC-1.1, AC-1.2, AC-1.3), S20-26 D-11: an add, a rename and a delete each show at
    /// once from their row mutation or `deleted` ids, without a read of the field list, as a real write
    /// reports it: the list no longer follows `source_vocabulary`.
    @Test func aFieldWriteShowsWithoutAListRead() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [seededField()])
        await warm(model, session: session)
        func reads() -> Int { store.script.calls(CoreMethod.listMetadataFields).count }

        var before = reads()
        store.nextWriteEffects = CatalogWriteEffects(lists: [.sourceVocabulary])
        model.openAdd()
        model.form.label = "Album code"
        await model.submit()
        #expect(model.fields.map(\.label).contains("Album code"))
        await settle(session)
        await session.settleWrites()
        #expect(reads() == before)

        before = reads()
        store.nextWriteEffects = CatalogWriteEffects(lists: [.sourceVocabulary])
        model.form.label = "Album"
        await model.submit()
        #expect(model.fields.map(\.label).contains("Album"))
        #expect(!model.fields.map(\.label).contains("Album code"))
        await settle(session)
        await session.settleWrites()
        #expect(reads() == before)

        before = reads()
        let id = model.fields.first { $0.label == "Album" }?.id ?? ""
        store.nextWriteEffects = fieldDeleteEffects(id)
        await model.askDelete()
        #expect(await model.confirmPendingImpact())
        #expect(!model.fields.map(\.label).contains("Album"))
        await settle(session)
        await session.settleWrites()
        #expect(reads() == before)
    }

    /// T-12 (AC-4.2): the header counts the rows the page shows.
    @Test func countLineCountsTheRowsShown() async {
        let (model, session) = makeModel(fields: [
            seededField(id: "1", label: "A"), seededField(id: "2", label: "B"),
            seededField(id: "3", label: "C"), seededField(id: "4", label: "D"),
            pluginField(id: "5"),
        ])
        await warm(model, session: session)
        #expect(model.countLine == L10n.Metadata.countLineWithPlugin(total: 5, seeded: 4, user: 0, plugin: 1))
    }

    /// F-6: no count line until the list has a value.
    @Test func countLineIsAbsentUntilTheListLoads() async {
        let (model, session) = makeModel(fields: [seededField(id: "1", label: "A")])
        #expect(model.countLine == nil)
        await warm(model, session: session)
        #expect(model.countLine != nil)
    }

    @Test func isDirtyTracksUnsavedEditsAndRevertClearsThem() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        #expect(!model.isDirty)
        model.form.label = "Changed"
        #expect(model.isDirty)
        model.revertEdit()
        #expect(!model.isDirty)
        #expect(model.form.label == "Grandma's album code")
    }

    @Test func canSubmitRequiresDirtyOnEditAndNonEmptyLabelOnAdd() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        #expect(!model.canSubmit)
        model.form.label = "Changed"
        #expect(model.canSubmit)

        model.revertEdit()
        model.openAdd()
        #expect(!model.canSubmit)
        model.form.label = "New field"
        #expect(model.canSubmit)
    }
    /// T-5 (AC-1.1, AC-1.2): the unknown text opens on the saved text, dirties the form, and Revert restores it.
    @Test func editingUnknownTextIsDirtyAndRevertRestoresIt() async {
        let (model, session) = makeModel(fields: [seededField(label: "Publisher", unknownText: "n.p.")])
        await warm(model, session: session)
        model.select("1")
        #expect(model.form.unknownText == "n.p.")
        #expect(!model.isDirty)
        #expect(!model.canSubmit)
        model.form.unknownText = "s.n."
        #expect(model.isDirty)
        #expect(model.canSubmit)
        model.revertEdit()
        #expect(model.form.unknownText == "n.p.")
        #expect(!model.isDirty)
    }

    /// T-6 (AC-1.3, AC-1.5, D-5): the edit sends the unknown text and, through the write's
    /// `field_boards`, stales the cached Source pages that hold the field.
    @Test func submitEditSendsUnknownTextAndStalesSourcePages() async throws {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [seededField(label: "Publisher", unknownText: "n.p.")])
        let workspaceKey = CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: "s1")
        session.setQueryValue(workspaceKey, value: CatalogSourceWorkspace(
            source: CatalogSource(id: "s1", ref: "SRC-1", sourceTypeID: "t1", title: "Alpha", description: ""),
            notes: [], metadata: [catalogMetadataEntry(seededField(label: "Publisher", unknownText: "n.p."))],
            artifacts: [], credibility: nil
        ))
        await warm(model, session: session)
        store.nextWriteEffects = CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["1"])])
        model.select("1")
        model.form.unknownText = "s.n."
        await model.submit()
        await settle(session)
        await session.settleWrites()

        #expect(model.draft.error == nil)
        #expect(store.fieldsByProject[projectDir]?.first?.unknownText == "s.n.")
        #expect(model.form.unknownText == "s.n.")
        #expect(session.toasts.cards.map(\.title) == [L10n.string(L10n.Metadata.toastUpdatedTitle)])
        let page: QueryHandle<CatalogSourceWorkspace> = try #require(session.queryHandle(workspaceKey))
        #expect(page.isStale)
    }

    /// T-7 (AC-2.1, AC-2.2): the add form starts empty and Add field creates with the text.
    @Test func submitAddCreatesFieldWithUnknownText() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [])
        await warm(model, session: session)
        model.openAdd()
        #expect(model.form.unknownText == "")
        model.form.label = "Census district"
        model.form.unknownText = "not stated"
        await model.submit()
        #expect(model.draft.error == nil)
        #expect(store.fieldsByProject[projectDir]?.first?.unknownText == "not stated")
        #expect(model.form.unknownText == "not stated")
    }

    // MARK: Delete

    @Test func deleteIsOfferedForSavedFieldsOnly() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        #expect(!model.showsDelete)

        model.select("2")
        #expect(model.showsDelete)

        model.openAdd()
        #expect(!model.showsDelete)
    }

    @Test func trashIsOfferedWhenUsedByOrPlugin() async {
        let (model, session) = makeModel(fields: [
            userField(),
            seededField(),
            pluginField(),
            userField(id: "4", label: "Notes", usedBy: 3),
        ])
        await warm(model, session: session)

        model.select("2")
        #expect(model.canDeleteSelectedField)
        #expect(model.deleteTooltip == L10n.Metadata.deleteField)
        #expect(model.deleteAccessibilityLabel == L10n.Metadata.deleteFieldAccessibility(label: "Grandma's album code"))

        model.select("1")
        #expect(model.canDeleteSelectedField)
        #expect(model.deleteTooltip == L10n.Metadata.deleteField)

        model.select("3")
        #expect(model.canDeleteSelectedField)
        #expect(model.deleteTooltip == L10n.Metadata.deleteField)

        model.select("4")
        #expect(model.canDeleteSelectedField)
        #expect(model.deleteTooltip == L10n.Metadata.deleteField)
    }

    @Test func unusedUserFieldConfirmDeletes() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        await model.askDelete()

        #expect(model.pendingImpact?.report.allowed == true)
        #expect(model.pendingImpact?.target.kind == "metadata_field")
        store.nextWriteEffects = fieldDeleteEffects("2")
        #expect(await model.confirmPendingImpact())
        #expect(model.fields.isEmpty)
        #expect(model.mode == .empty)
        #expect(store.fieldsByProject[projectDir]?.isEmpty == true)
    }

    @Test func unusedSeededFieldConfirmDeletes() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [seededField()])
        await warm(model, session: session)
        model.select("1")
        await model.askDelete()

        #expect(model.pendingImpact?.report.allowed == true)
        store.nextWriteEffects = fieldDeleteEffects("1")
        #expect(await model.confirmPendingImpact())
        #expect(model.fields.isEmpty)
        #expect(store.fieldsByProject[projectDir]?.isEmpty == true)
    }

    @Test func openURLUsesOnlyOpenHref() {
        var entry = CatalogMetadataEntry(
            field: seededField(), valueText: "www.example.org", hasValue: true, suggested: false, sortOrder: 0
        )
        #expect(entry.openURL == nil)

        entry.openHref = "https://example.org"
        #expect(entry.openURL == URL(string: "https://example.org"))
    }

    @Test func fieldUsedByTwoSourcesShowsInboundNotice() async {
        let store = FakeStore()
        let field = userField(usedBy: 2)
        store.sourcesByProject[projectDir] = [
            CatalogSource(id: "s1", ref: "SRC-AAAAA", sourceTypeID: "t1", title: "Parish", description: ""),
            CatalogSource(id: "s2", ref: "SRC-BBBBB", sourceTypeID: "t1", title: "Census", description: ""),
        ]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s1")] = [
            CatalogMetadataEntry(field: field, valueText: "a", hasValue: true, suggested: false, sortOrder: 0),
        ]
        store.metadataByOwner[MetadataOwner(level: .source, id: "s2")] = [
            CatalogMetadataEntry(field: field, valueText: "b", hasValue: true, suggested: false, sortOrder: 0),
        ]
        let (model, session) = makeModel(store: store, fields: [field])
        await warm(model, session: session)
        model.select("2")
        #expect(model.canDeleteSelectedField)
        await model.askDelete()

        let report = model.pendingImpact?.report
        #expect(report?.allowed == false)
        #expect(report?.gate == .inbound)
        #expect(report?.groups.first?.via == "source_metadata.field_id")
        #expect(report?.groups.first?.total == 2)
        #expect(report?.groups.first?.total == model.selectedField?.usedBy)
        #expect(report?.groups.first?.listed.map(\.ref) == ["SRC-AAAAA", "SRC-BBBBB"])
        #expect(await model.confirmPendingImpact() == false)
        #expect(store.fieldsByProject[projectDir]?.map(\.id) == ["2"])
        #expect(model.fields.map(\.id) == ["2"])
    }

    @Test func pluginFieldOriginLockedTrashStillOffered() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [pluginField()])
        await warm(model, session: session)
        model.select("3")
        #expect(model.canDeleteSelectedField)
        await model.askDelete()

        #expect(model.pendingImpact?.report.allowed == false)
        #expect(model.pendingImpact?.report.gate == .originLocked)
        #expect(await model.confirmPendingImpact() == false)
        #expect(store.fieldsByProject[projectDir]?.map(\.id) == ["3"])
    }

    @Test func cancelDeleteClosesTheConfirmationAndKeepsTheField() async {
        let (model, session) = makeModel(fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        await model.askDelete()
        model.cancelDelete()

        #expect(model.pendingDeleteField == nil)
        #expect(model.pendingImpact == nil)
        #expect(model.fields.count == 1)
        #expect(model.selectedField?.id == "2")
    }

    @Test func confirmPendingImpactRemovesTheFieldClearsSelectionAndToasts() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [seededField(), userField()])
        await warm(model, session: session)
        model.select("2")
        await model.askDelete()
        #expect(model.pendingImpact?.report.allowed == true)
        store.nextWriteEffects = fieldDeleteEffects("2")
        let deleted = await model.confirmPendingImpact()

        #expect(deleted)
        #expect(model.fields.map(\.id) == ["1"])
        #expect(store.fieldsByProject[projectDir]?.map(\.id) == ["1"])
        #expect(model.selectedField == nil)
        #expect(model.pendingDeleteField == nil)
        #expect(!model.isDeleting)
        #expect(session.toasts.cards == [ToastCard(
            .success,
            L10n.string(L10n.Metadata.toastDeletedTitle),
            L10n.Metadata.toastDeletedBody(label: userField().label)
        )])
        await settle(session)
    }

    @Test func confirmPendingImpactKeepsTheSheetOpenWhenTheStoreRefuses() async {
        let store = FakeStore()
        let (model, session) = makeModel(store: store, fields: [userField()])
        await warm(model, session: session)
        model.select("2")
        await model.askDelete()
        store.fieldsByProject[projectDir] = [userField(usedBy: 4)]
        let deleted = await model.confirmPendingImpact()

        #expect(!deleted)
        #expect(model.fields.count == 1)
        #expect(model.pendingDeleteField?.id == "2")
        #expect(model.pendingImpact?.report.allowed == false)
        #expect(model.pendingImpact?.report.gate == .inbound)
        #expect(model.deleteError == nil)
    }

    @Test func syncSelectionAppliesFieldAfterWarm() async {
        let (model, session) = makeModel(fields: [seededField(id: "1", label: "Author")])
        await warm(model, session: session)
        let outcome = model.syncSelection(
            from: WorkspaceLocation(section: .metadata, fieldId: "1", title: "Author")
        )
        #expect(outcome == .applied)
        #expect(model.selectedField?.id == "1")
    }

    @Test func syncSelectionMissingDeepId() async {
        let (model, session) = makeModel(fields: [seededField(id: "1")])
        await warm(model, session: session)
        let outcome = model.syncSelection(
            from: WorkspaceLocation(section: .metadata, fieldId: "gone", title: "Missing")
        )
        #expect(outcome == .missingDeepId)
        #expect(model.selectedField == nil)
    }

    @Test func syncSelectionFromSectionRootClearsSelection() async {
        let (model, session) = makeModel(fields: [seededField(id: "1")])
        await warm(model, session: session)
        model.select("1")
        let outcome = model.syncSelection(from: .sectionRoot(.metadata))
        #expect(outcome == .applied)
        #expect(model.selectedField == nil)
    }

    private func fieldLocation(_ id: String, _ title: String) -> WorkspaceLocation {
        WorkspaceLocation(section: .metadata, fieldId: id, title: title)
    }

    /// T-4 (AC-2.1, AC-2.3, D-5).
    @Test func whileAddingOnlyItsOwnPlaceKeepsTheForm() async {
        let (model, session) = makeModel(fields: [seededField(id: "1"), seededField(id: "2", label: "Parish")])
        await warm(model, session: session)

        model.select("1")
        model.openAdd()
        #expect(model.syncSelection(from: fieldLocation("1", "Author")) == .ignored)
        #expect(model.mode == .adding(resumeID: "1"))
        #expect(model.syncSelection(from: fieldLocation("2", "Parish")) == .applied)
        #expect(model.mode == .editing(id: "2"))

        model.openAdd()
        #expect(model.syncSelection(from: fieldLocation("2", "Parish")) == .ignored)
        #expect(model.syncSelection(from: .sectionRoot(.metadata)) == .applied)
        #expect(model.mode == .empty)

        model.openAdd()
        #expect(model.syncSelection(from: .sectionRoot(.metadata)) == .ignored)
        #expect(model.isAdding)
    }

    /// T-3 (AC-1.1, AC-1.2, AC-1.3).
    @Test func addFieldKeepsAnEditsTypedChanges() async {
        let store = FakeStore()
        let (model, session) = makeModel(
            store: store, fields: [seededField(id: "1"), seededField(id: "2", label: "Parish")]
        )
        await warm(model, session: session)
        model.select("1")
        model.form.label = "Authors"
        let shown = model.draft.showRequest

        model.openAdd()
        #expect(model.mode == .editing(id: "1"))
        #expect(model.form.label == "Authors")
        #expect(model.draft.refusalCount == 1)
        #expect(model.draft.showRequest == shown + 1)

        model.revertEdit()
        model.openAdd()
        #expect(model.mode == .adding(resumeID: "1"))
        model.cancelAdd()
        #expect(model.mode == .editing(id: "1"))

        model.form.label = "Authors"
        let hold = store.script.hold(CoreMethod.updateMetadataField)
        hold.isOn = true
        let saving = Task { await model.submit() }
        await hold.untilSuspended(1)
        model.openAdd()
        #expect(model.mode == .editing(id: "1"))
        #expect(model.draft.refusalCount == 2)
        hold.release()
        _ = await saving.value
    }

    @Test func createAndDeleteCommitThroughWorkspaceNavigation() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("fields-nav-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("history.json")
        let navigation = WorkspaceNavigation()
        navigation.attachProject(uuid: "00000000-0000-7000-8000-0000000000bb", fileURL: url)
        navigation.go(to: .sectionRoot(.metadata))

        let store = FakeStore()
        let (model, session) = makeModel(store: store)
        await warm(model, session: session)
        model.openAdd()
        model.form.label = "Album code"
        if let location = await model.submit() {
            navigation.go(to: location)
        }
        #expect(navigation.currentLocation.fieldId == model.fields.first?.id)
        #expect(navigation.canGoBack)

        await model.askDelete()
        let createdId = model.fields.first?.id ?? ""
        store.nextWriteEffects = fieldDeleteEffects(createdId)
        #expect(await model.confirmPendingImpact())
        navigation.fallbackToSectionRoot()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(navigation.currentLocation.fieldId == nil)
    }

    private func setFields(_ fields: [CatalogMetadataField], session: WorkspaceSession) {
        session.setQueryValue(MetadataModel.fieldsListKey(for: session), value: fields)
    }

    /// T-8 (D-9, AC-2.2): a reload of the fields list re-runs the selection on the same field and
    /// leaves the edit as typed.
    @Test func aReloadKeepsTheEdit() async {
        let (model, session) = makeModel(fields: [seededField(id: "1"), userField(id: "2")])
        await warm(model, session: session)
        model.select("2")
        model.form.description = "x"
        #expect(model.isDirty)

        setFields([seededField(id: "1"), userField(id: "2")], session: session)
        _ = model.syncSelection(from: WorkspaceLocation(section: .metadata, fieldId: "2", title: "Album"))

        #expect(model.form.description == "x")
        #expect(model.isDirty)
        #expect(model.mode == .editing(id: "2"))
    }

    /// T-9 (D-8, D-9): a selection elsewhere closes the draft; a field that is gone reads as not dirty.
    @Test func selectionElsewhereOrADeleteClosesTheDraft() async {
        let (model, session) = makeModel(fields: [seededField(id: "1"), userField(id: "2")])
        await warm(model, session: session)
        model.select("2")
        model.form.description = "x"
        #expect(model.isDirty)

        model.select("1")
        #expect(!model.isDirty)
        #expect(!model.draft.isOpen)
        #expect(model.form == MetadataModel.Draft(field: seededField(id: "1")))

        model.select("2")
        model.form.description = "x"
        #expect(model.isDirty)
        setFields([seededField(id: "1")], session: session)
        #expect(!model.isDirty)
        #expect(model.unsavedEntry.state() == nil)
    }

    /// T-10 (D-10, D-11, AC-2.3 to AC-2.6): the entry names what is unsaved, and a refusal fails the save.
    @Test func theEntryNamesReportsAndFails() async {
        let (model, session) = makeModel(fields: [userField(id: "2", label: "Album code")])
        await warm(model, session: session)
        model.select("2")
        let entry = model.unsavedEntry
        #expect(entry.state() == nil)

        model.form.label = "Album codes"
        #expect(entry.state() == .dirty)
        #expect(entry.label() == "the changes to this metadata field")
        entry.discard()
        #expect(entry.state() == nil)
        #expect(model.form.label == "Album code")

        model.openAdd()
        #expect(entry.state() == nil)
        model.form.label = "Parish"
        #expect(entry.state() == .dirty)
        #expect(entry.label() == "the new metadata field")
        model.form.label = ""
        #expect(entry.state() == nil)

        // A colliding add fails and keeps the draft with its error.
        model.form.label = "Album  Code!"
        await model.submit()
        #expect(entry.saveFailed())
        #expect(model.draft.error == L10n.Errors.metadataDuplicateKey(key: "album-code"))
        #expect(entry.state() == .dirty)

        // A blank label is refused before the engine is asked.
        model.form.label = ""
        await model.submit()
        #expect(model.draft.error == L10n.string(L10n.Metadata.errorLabelRequired))

        // A saved edit leaves nothing unsaved.
        model.cancelAdd()
        model.select("2")
        model.form.description = "Changed"
        await model.submit()
        #expect(model.draft.error == nil)
        #expect(entry.state() == nil)
        #expect(!entry.saveFailed())
        #expect(model.form.description == "Changed")
    }
}

private func fieldDeleteEffects(_ id: String) -> CatalogWriteEffects {
    CatalogWriteEffects(
        lists: [.sourceVocabulary],
        deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: [id])]
    )
}
