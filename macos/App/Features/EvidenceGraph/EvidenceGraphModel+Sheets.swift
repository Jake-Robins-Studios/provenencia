import Foundation

/// The create and edit sheet: opening it, cancelling it, saving it.
extension EvidenceGraphModel {
    /// Differs from the seed: the default create label, or the subject as it
    /// was when Edit opened. An untouched sheet is clean.
    var formSheetIsDirty: Bool {
        sheet?.form?.isDirty ?? false
    }

    /// Opens the create dialog at the snapped cell (tool must be armed).
    func beginCreate(at gridPoint: CGPoint) {
        guard canCite, let kind = tool?.placingKind, sheet == nil, !isSaving else { return }
        let cell = EvidenceGraphPlacement.cell(at: gridPoint)
        let draft = CreateDraft(
            label: L10n.string(kind.descriptor.copy.graphDefaultLabel),
            description: ""
        )
        sheet = .create(
            kind,
            at: CatalogGridCell(gridX: cell.gridX, gridY: cell.gridY),
            form: EvidenceGraphCardForm(draft: draft)
        )
        clearHover()
    }

    /// Opens the shared create/edit sheet prefilled for an existing subject.
    func beginEdit(subjectID: String) {
        guard sheet == nil, !isSaving else { return }
        let snapshot = currentSnapshot()
        let kind: EvidenceGraphSheet.CardKind
        let draft: CreateDraft
        if let primary = primary(in: snapshot, id: subjectID) {
            kind = .primary(primary.kind)
            draft = CreateDraft(
                label: primary.subject.label,
                description: primary.subject.description
            )
        } else if let bridge = snapshot?.bridges.first(where: { $0.id == subjectID }) {
            kind = .bridge(bridge.kind)
            draft = CreateDraft(
                label: bridge.subject.label,
                description: bridge.subject.description
            )
        } else {
            return
        }
        selectSubject(id: subjectID)
        sheet = .edit(subjectID: subjectID, kind: kind, form: EvidenceGraphCardForm(draft: draft))
        disarm()
    }

    func cancelSheet() {
        if case .edit = sheet {
            cancelEdit()
        } else {
            cancelCreate()
        }
    }

    func cancelEdit() {
        guard !isSaving else { return }
        if case .edit = sheet { sheet = nil }
    }

    func cancelCreate() {
        guard !isSaving else { return }
        if case .create = sheet { sheet = nil }
        disarm()
    }

    /// Creates a primary subject + position.
    @discardableResult
    func confirmCreate() async -> String? {
        await confirmPrimaryCreate()
    }

    @discardableResult
    func confirmEdit() async -> String? {
        guard case .edit(let subjectID, _, let form) = sheet, !isSaving else { return nil }
        let snapshot = currentSnapshot()
        let storedLabel: String
        if let bridge = snapshot?.bridges.first(where: { $0.id == subjectID }) {
            storedLabel = bridge.subject.label
        } else {
            let trimmed = form.draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                sheet?.form?.labelError = L10n.string(L10n.EvidenceGraph.labelRequired)
                return nil
            }
            storedLabel = trimmed
        }

        isSaving = true
        defer { isSaving = false }
        sheet?.form?.labelError = nil
        sheet?.form?.saveError = nil
        do {
            let (_, effects) = try await store.updateSubject(
                projectDir: session.projectKey.projectDir,
                userID: userID,
                subjectID: subjectID,
                label: storedLabel,
                description: form.draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            session.apply(effects)
            sheet = nil
            selectSubject(id: subjectID)
            return subjectID
        } catch {
            sheet?.form?.saveError = L10n.Errors.message(for: error)
            return nil
        }
    }

    @discardableResult
    private func confirmPrimaryCreate() async -> String? {
        guard case .create(let kind, let cell, let form) = sheet, !isSaving else { return nil }
        let trimmed = form.draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            sheet?.form?.labelError = L10n.string(L10n.EvidenceGraph.labelRequired)
            return nil
        }
        guard let typeID = typeIDByKind[kind.rawValue] else {
            sheet?.form?.saveError = L10n.string(L10n.EvidenceGraph.typesUnavailable)
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        sheet?.form?.labelError = nil
        sheet?.form?.saveError = nil
        do {
            let (created, effects) = try await store.createSubject(
                projectDir: session.projectKey.projectDir,
                userID: userID,
                graphID: graphID,
                subjectTypeID: typeID,
                label: trimmed,
                description: form.draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
                placement: cell
            )
            session.apply(effects)
            sheet = nil
            disarm()
            return created.id
        } catch {
            sheet?.form?.saveError = L10n.Errors.message(for: error)
            return nil
        }
    }
}
