import Foundation
import Observation

/// The Metadata detail pane's mode: illegal
/// combinations of "adding" plus "a row is selected" are unrepresentable.
enum VocabularyPaneMode: Equatable {
    case empty
    case viewing(id: String)
    case adding(resumeID: String?)
    case editing(id: String)
}

/// State for the **Metadata** workspace destination (S2-02 board /
/// S2-15 PR): browse/search/sort the project's `source_metadata_fields`
/// vocabulary, and create or edit project rows (`user` and create-time
/// `provenencia` starters). Plugin-origin rows stay view-only — see
/// `isSelectedFieldLocked`.
@MainActor
@Observable
final class MetadataModel {
    /// The add/edit form's in-progress values. `key` is never part of this —
    /// it's minted server-side from `label` (`FieldSlug.kebab` mirrors the
    /// preview client-side; the engine is the source of truth).
    struct Draft: Equatable {
        var label: String
        var dataType: String
        var description: String
        var unknownText: String
        /// The field being edited; nil is the add form. Typing never writes it: the draft finds its
        /// field by it.
        var fieldID: String?

        init(label: String, dataType: String, description: String, unknownText: String, fieldID: String? = nil) {
            self.label = label
            self.dataType = dataType
            self.description = description
            self.unknownText = unknownText
            self.fieldID = fieldID
        }

        /// The add form with nothing typed.
        static let blank = Draft(label: "", dataType: CatalogFieldDataType.text, description: "", unknownText: "")
    }

    private(set) var sortAscending = true

    /// Detail-pane mode — see `VocabularyPaneMode` for the invariants.
    private(set) var mode: VocabularyPaneMode = .empty
    /// The add/edit form's draft: it opens on the first change, outlives a reload of the fields list,
    /// and ends only by its own Save, Cancel or Revert, or by a selection of another field.
    /// Read the form through ``form``.
    let draft: PVInlineDraft<Draft>

    let deleteImpact = DeleteImpactFlow()
    var pendingImpact: PVDeleteImpactRequest? {
        get { deleteImpact.request }
        set { deleteImpact.applyRequest(newValue) }
    }
    var isDeleting: Bool { deleteImpact.isRunning }
    var deleteError: String? { deleteImpact.error }

    private let userID: String
    private let store: any GenealogyStore
    private let session: WorkspaceSession

    init(
        session: WorkspaceSession,
        userID: String,
        store: any GenealogyStore
    ) {
        self.session = session
        self.userID = userID
        self.store = store
        draft = PVInlineDraft(saved: { [session] open in
            guard let open else { return nil }
            guard let id = open.fieldID else { return .blank }
            return Self.fields(in: session).first { $0.id == id }.map(Draft.init(field:))
        })
    }

    // MARK: Session handles

    static func fieldsListKey(for session: WorkspaceSession) -> CatalogQueryKey {
        CatalogQueryKey.metadataFieldsList(project: session.projectKey)
    }

    func warmFieldsQuery() {
        let _: QueryHandle<[CatalogMetadataField]> = session.query(Self.fieldsListKey(for: session))
    }

    static func fields(in session: WorkspaceSession) -> [CatalogMetadataField] {
        session.queryHandle(Self.fieldsListKey(for: session))?.value ?? []
    }

    var fields: [CatalogMetadataField] { Self.fields(in: session) }

    var isLoading: Bool {
        guard let handle: QueryHandle<[CatalogMetadataField]> = session.queryHandle(Self.fieldsListKey(for: session))
        else { return true }
        return handle.status == .loading && fields.isEmpty
    }

    /// The shared lists this page is built from that have not loaded; the page shows
    /// `SharedListNotLoadedState` in place of the list while any has not.
    var unloadedLists: [WorkspaceSharedList] {
        session.unloadedSharedLists(among: [.metadataFields])
    }

    // MARK: Derived

    var visibleFields: [CatalogMetadataField] {
        fields.sorted { a, b in
            let order = a.label.localizedCaseInsensitiveCompare(b.label)
            return sortAscending ? order == .orderedAscending : order == .orderedDescending
        }
    }

    var isAdding: Bool {
        if case .adding = mode { return true }
        return false
    }

    var selectedField: CatalogMetadataField? {
        switch mode {
        case .viewing(let id), .editing(let id):
            return fields.first { $0.id == id }
        case .empty, .adding:
            return nil
        }
    }

    var isSelectedFieldLocked: Bool {
        if case .viewing = mode { return true }
        return false
    }

    /// What the form shows: the draft while it is open, else what is saved (the blank add form, or
    /// the selected field). Setting it types into the draft, which opens on the first change.
    var form: Draft {
        get { draft.current ?? savedForm }
        set { draft.current = newValue }
    }

    /// What the form shows with no draft open; the pane binds the draft over it.
    var savedForm: Draft {
        switch mode {
        case .empty, .adding: .blank
        case .viewing, .editing: selectedField.map(Draft.init(field:)) ?? .blank
        }
    }

    var draftKey: String {
        FieldSlug.kebab(form.label)
    }

    /// The draft differs from what is saved: an edit's changes, or an add form with anything typed.
    var isDirty: Bool { draft.isDirty }

    var canSubmit: Bool {
        guard !draft.isSaving, !form.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        return isAdding || isDirty
    }

    var showsDelete: Bool { !isAdding && selectedField != nil }

    var canDeleteSelectedField: Bool { selectedField != nil }

    var deleteTooltip: LocalizedStringResource { L10n.Metadata.deleteField }

    var deleteAccessibilityLabel: String {
        guard let field = selectedField else {
            return L10n.string(L10n.Metadata.deleteField)
        }
        return L10n.Metadata.deleteFieldAccessibility(label: field.label)
    }

    var pendingDeleteField: CatalogMetadataField? {
        guard let id = deleteImpact.request?.target.id else { return nil }
        return fields.first { $0.id == id }
    }

    /// Nil until the list has a value, so the header shows no zero counts.
    var countLine: String? {
        let handle: QueryHandle<[CatalogMetadataField]>? = session.queryHandle(Self.fieldsListKey(for: session))
        guard handle?.value != nil else { return nil }
        if fields.pluginCount > 0 {
            return L10n.Metadata.countLineWithPlugin(
                total: fields.count, seeded: fields.seededCount, user: fields.userCount, plugin: fields.pluginCount
            )
        }
        return L10n.Metadata.countLine(total: fields.count, seeded: fields.seededCount, user: fields.userCount)
    }

    // MARK: Selection

    /// Reconciles list/detail state to `location` when rows are already cached.
    @discardableResult
    func syncSelection(from location: WorkspaceLocation) -> WorkspaceLocationReconcile {
        guard location.section == .metadata else { return .ignored }
        guard let handle: QueryHandle<[CatalogMetadataField]> = session.queryHandle(Self.fieldsListKey(for: session)),
              handle.status == .ready || !fields.isEmpty else { return .ignored }
        if case .adding(let resumeID) = mode, location.fieldId == resumeID { return .ignored }
        if let fieldId = location.fieldId {
            guard applySelection(fieldId) else {
                mode = .empty
                return .missingDeepId
            }
            return .applied
        }
        clearHistorySelection()
        return .applied
    }

    func toggleLabelSort() {
        sortAscending.toggle()
    }

    func select(_ id: String) {
        _ = applySelection(id)
    }

    @discardableResult
    private func applySelection(_ id: String) -> Bool {
        guard let field = fields.first(where: { $0.id == id }) else { return false }
        if draft.opened?.fieldID != id { draft.close() }
        mode = CatalogOrigin.isPlugin(field.origin) ? .viewing(id: id) : .editing(id: id)
        return true
    }

    func clearHistorySelection() {
        draft.close()
        mode = .empty
    }

    func openAdd() {
        guard !draft.refuseReplacement() else { return }
        let resumeID: String? = switch mode {
        case .viewing(let id), .editing(let id): id
        case .empty, .adding: nil
        }
        draft.close()
        mode = .adding(resumeID: resumeID)
    }

    func cancelAdd() {
        guard case .adding(let resumeID) = mode else { return }
        draft.close()
        if let resumeID {
            select(resumeID)
        } else {
            mode = .empty
        }
    }

    func revertEdit() {
        guard case .editing = mode else { return }
        draft.close()
    }

    /// The page's entry on the window's list of unsaved work: the form's draft, named by what it is.
    var unsavedEntry: PVUnsavedAsked {
        draft.unsavedEntry(label: { [weak self] in
            L10n.string(self?.isAdding == true ? L10n.Metadata.unsavedNewField : L10n.Metadata.unsavedChanges)
        })
    }

    func askDelete() async {
        guard let field = selectedField else { return }
        await deleteImpact.ask(
            kind: .metadataField,
            id: field.id,
            ref: field.key,
            title: field.label
        ) {
            try await self.store.getDeleteImpact(
                projectDir: self.session.projectKey.projectDir,
                kind: .metadataField,
                id: field.id
            )
        }
    }

    func cancelDelete() {
        deleteImpact.cancel()
    }

    @discardableResult
    func confirmPendingImpact() async -> Bool {
        guard let field = pendingDeleteField else { return false }
        return await deleteImpact.confirm { target in
            do {
                let effects = try await session.saving {
                    try await store.deleteMetadataField(
                        projectDir: session.projectKey.projectDir,
                        userID: userID,
                        fieldID: target.id
                    )
                }
                session.apply(effects)
                draft.close()
                mode = .empty
                session.toasts.add(
                    tone: .success,
                    title: L10n.string(L10n.Metadata.toastDeletedTitle),
                    message: L10n.Metadata.toastDeletedBody(label: field.label)
                )
            } catch is CatalogSavedWithoutRow {
                draft.close()
                mode = .empty
            }
        }
    }

    /// Saves the open form. Returns the new field's place after an add, for the caller to go to
    /// once it is saved; nil after an edit or a refusal (the form shows `draft.error`).
    @discardableResult
    func submit() async -> WorkspaceLocation? {
        switch mode {
        case .empty, .viewing: return nil
        case .adding, .editing: break
        }
        if !draft.isOpen { draft.begin(with: form) }
        var created: WorkspaceLocation?
        await draft.save { value in
            let label = value.label.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !label.isEmpty else {
                return .kept(error: L10n.string(L10n.Metadata.errorLabelRequired))
            }
            if isAdding && FieldSlug.kebab(label).isEmpty {
                return .kept(error: L10n.string(L10n.Metadata.errorUnslugifiable))
            }
            do {
                switch mode {
                case .adding:
                    let (field, effects) = try await session.saving {
                        try await store.createMetadataField(
                            projectDir: session.projectKey.projectDir, userID: userID,
                            label: label, dataType: value.dataType, description: value.description,
                            unknownText: value.unknownText
                        )
                    }
                    session.apply(effects, .createdMetadataField(field))
                    mode = .editing(id: field.id)
                    session.toasts.add(
                        tone: .success,
                        title: L10n.string(L10n.Metadata.toastAddedTitle),
                        message: L10n.Metadata.toastAddedBody(label: field.label, key: field.key)
                    )
                    created = WorkspaceLocation(section: .metadata, fieldId: field.id, title: field.label)
                case .editing(let id):
                    let (updated, effects) = try await session.saving {
                        try await store.updateMetadataField(
                            projectDir: session.projectKey.projectDir, userID: userID, fieldID: id,
                            label: label, dataType: value.dataType, description: value.description,
                            unknownText: value.unknownText
                        )
                    }
                    session.apply(effects, .updatedMetadataField(updated))
                    mode = .editing(id: updated.id)
                    session.toasts.add(
                        tone: .success,
                        title: L10n.string(L10n.Metadata.toastUpdatedTitle),
                        message: L10n.Metadata.toastUpdatedBody(label: updated.label, key: updated.key)
                    )
                case .empty, .viewing:
                    break
                }
                return .saved
            } catch is CatalogSavedWithoutRow {
                // A create saved with no field to go to: the add form was its draft, so the page is empty.
                if case .adding = mode { mode = .empty }
                return .saved
            } catch {
                return .kept(error: L10n.Errors.message(for: error))
            }
        }
        // The add form was the draft of no field: once its field exists the page shows that field's
        // own form, and text typed during the save is dropped.
        if created != nil { draft.close() }
        return created
    }
}

extension MetadataModel.Draft {
    init(field: CatalogMetadataField) {
        self.init(
            label: field.label, dataType: field.dataType,
            description: field.description, unknownText: field.unknownText,
            fieldID: field.id
        )
    }
}
