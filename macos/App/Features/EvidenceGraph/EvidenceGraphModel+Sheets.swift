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
        case .rowValue: cancelRowValue()
        case .create, nil: cancelCreate()
        }
    }

    /// The labels a sheet's title and subtitle read, from the ids it was opened with: a Property's
    /// and a Subject's, empty for one that has gone and for no Subject (a New term sheet has none).
    func sheetLabels(propertyID: String, subjectID: String?) -> (property: String, subject: String) {
        (
            entry.entry.vocabulary.property(id: propertyID)?.label ?? "",
            subjectID.flatMap { currentSnapshot()?.primary(id: $0)?.subject.label } ?? ""
        )
    }

    /// What a value sheet reads of the open row: typed work, Save open, a write running. A picture
    /// also waits for an image it can save and a citation that has a page.
    var rowSheetState: EvidenceGraphSheet.RowState {
        let picture = pictureSheet.map { !($0.drawing.imageBlocksSave || $0.drawing.input.needsPage) } ?? true
        return EvidenceGraphSheet.RowState(
            isDirty: entry.draft.isDirty,
            canConfirm: entry.hasValue && !entry.draft.isSaving && picture,
            isRunning: entry.draft.isSaving
        )
    }

    /// The open row asked for its value sheet. A name or a date opens at once. A new picture opens
    /// on the selected Citation, with the Artifact shown, once the Citation can take one; with none
    /// selected, or with no page in the file, the row says why and goes back. An edit of a picture
    /// opens at once on its own Citation, whose read and the file's load follow.
    func openValueSheet(_ value: EvidenceCardValueSheet) {
        guard value.kind == .depiction else {
            sheet = .rowValue(value)
            return
        }
        switch value.target {
        case .add:
            guard let citationID = citations.selectedCitationID,
                  let citation = citations.listedCitationsHandle?.value?.first(where: { $0.id == citationID })?.citation,
                  let artifact = citations.shownRow?.artifact
            else {
                entry.refuseSheet(L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation))
                return
            }
            let rule = DepictionDrawingInput(
                locator: CitationLocatorDraft.decode(citation.locatorJSON), citationIsSaved: true,
                artifact: artifact, draft: nil, savedDraft: nil, isBlocked: false
            )
            guard !rule.needsPage else {
                entry.refuseSheet(L10n.string(L10n.Depiction.needsPage))
                return
            }
            let picture = makePictureSheet()
            sheet = .rowValue(value)
            picture.loadTask = Task { [projectDir = session.projectKey.projectDir] in
                await picture.load(citation: citation, artifact: artifact, projectDir: projectDir)
            }
        case .edit(let observationID, let subjectID):
            let picture = makePictureSheet()
            sheet = .rowValue(value)
            picture.loadTask = Task { [weak self, weak picture] in
                guard let self, let picture else { return }
                guard let citationID = entry.savedObservation(observationID, subjectID: subjectID)?.citationID,
                      let citation = await rowCitation(id: citationID),
                      let artifact = citations.artifactRows.first(where: { $0.id == citation.artifactID })?.artifact,
                      pictureSheet === picture
                else {
                    picture.stopWaiting()
                    return
                }
                await picture.load(
                    citation: citation, artifact: artifact, projectDir: session.projectKey.projectDir
                )
            }
        }
    }

    func makePictureSheet() -> EvidenceCardPictureSheet {
        let picture = EvidenceCardPictureSheet(entry: entry, store: store)
        pictureSheet = picture
        return picture
    }

    func dropPictureSheet() {
        pictureSheet?.loadTask?.cancel()
        pictureSheet = nil
    }

    /// Cancel or Escape on a value sheet: the row goes back to its property step, or closes if it
    /// edits a saved row. The sheet stays while a write runs.
    func cancelRowValue() {
        guard case .rowValue = sheet, entry.cancelValueSheet() else { return }
        sheet = nil
    }

    /// Save on a value sheet: the open row writes its value as a typed row does. False keeps the
    /// sheet open with the row's error; true closes it, a new row's fresh row ready for the next.
    @discardableResult
    func confirmRowValue() async -> Bool {
        guard case .rowValue = sheet, await entry.handle(.submit) else { return false }
        sheet = nil
        return true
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

    /// Opens the Move to Citation sheet on a saved row. Filled in with the sheet.
    func beginMoveRow(observationID: String, subjectID: String) {}

    /// Opens the Move to Citation sheet on a cited connection's sentence. Filled in with the sheet.
    func beginMoveSentence(subjectID: String) {}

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
