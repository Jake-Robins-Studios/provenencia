import Foundation

/// The create and edit sheet: opening it, cancelling it, saving it.
extension EvidenceGraphModel {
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
        if let primary = snapshot?.primary(id: subjectID) {
            kind = .primary(primary.kind)
            draft = CreateDraft(
                label: primary.subject.label,
                description: primary.subject.description
            )
        } else if let bridge = snapshot?.bridge(id: subjectID) {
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
        switch sheet {
        case .edit: cancelEdit()
        case .newTerm: cancelNewTerm()
        case .create, nil: cancelCreate()
        }
    }

    /// The label of the Property a New term sheet adds to, for its title.
    func newTermPropertyLabel(_ draft: ObservationNewTermDraft) -> String {
        entry.entry.vocabulary.property(id: draft.propertyID)?.label ?? ""
    }

    func cancelNewTerm() {
        guard case .newTerm(let draft) = sheet, !draft.isSaving else { return }
        sheet = nil
    }

    /// Adds the sheet's term to the open row's Property and makes it the row's value. False keeps
    /// the sheet open with its error; the row's cursor returns when the sheet has gone.
    @discardableResult
    func confirmNewTerm() async -> Bool {
        guard case .newTerm(var draft) = sheet, let label = draft.beginConfirm() else { return false }
        sheet = .newTerm(draft)
        do {
            let term = try await entry.entry.addTerm(propertyID: draft.propertyID, label: label)
            sheet = nil
            entry.finishNewTerm(term)
            return true
        } catch {
            draft.fail(L10n.Errors.message(for: error))
            if case .newTerm = sheet { sheet = .newTerm(draft) }
            return false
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

    @discardableResult
    func confirmEdit() async -> String? {
        guard case .edit(let subjectID, let kind, let form) = sheet, !isSaving else { return nil }
        let storedLabel: String
        switch kind {
        case .bridge:
            storedLabel = form.baseline.label
        case .primary:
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
            let (_, effects) = try await session.saving {
                try await store.updateSubject(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    subjectID: subjectID,
                    label: storedLabel,
                    description: form.draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
            session.apply(effects)
            sheet = nil
            selectSubject(id: subjectID)
            return subjectID
        } catch is CatalogSavedWithoutRow {
            sheet = nil
            selectSubject(id: subjectID)
            return subjectID
        } catch {
            sheet?.form?.saveError = L10n.Errors.message(for: error)
            return nil
        }
    }

    /// Creates a primary subject + position. `.saved` carries the new Subject's id; `.savedWithoutRow`
    /// closes the sheet with nothing to select.
    @discardableResult
    func confirmCreate() async -> CatalogSheetSave<String> {
        guard case .create(let kind, let cell, let form) = sheet, !isSaving else { return .failed }
        let trimmed = form.draft.label.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            sheet?.form?.labelError = L10n.string(L10n.EvidenceGraph.labelRequired)
            return .failed
        }
        guard let typeID = typeIDByKind[kind.rawValue] else {
            sheet?.form?.saveError = L10n.string(L10n.EvidenceGraph.typesUnavailable)
            return .failed
        }

        isSaving = true
        defer { isSaving = false }
        sheet?.form?.labelError = nil
        sheet?.form?.saveError = nil
        do {
            let (created, effects) = try await session.saving {
                try await store.createSubject(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    graphID: graphID,
                    subjectTypeID: typeID,
                    label: trimmed,
                    description: form.draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
                    placement: cell
                )
            }
            session.apply(effects)
            sheet = nil
            disarm()
            return .saved(created.id)
        } catch is CatalogSavedWithoutRow {
            sheet = nil
            disarm()
            return .savedWithoutRow
        } catch {
            sheet?.form?.saveError = L10n.Errors.message(for: error)
            return .failed
        }
    }
}
