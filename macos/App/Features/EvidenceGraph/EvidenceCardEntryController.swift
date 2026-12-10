import Foundation
import Observation

/// A subject card's open row: the draft of the Observation being typed, the step it is on and the
/// live view that holds its control. It talks to the store through ``ObservationEntryModel``, the
/// one entry model the composer shares, and knows no canvas, layout store or location.
///
/// The graph model builds one (`entry`) and ends its draft when the selection moves off the open
/// Subject, a tool is armed or another card's action runs (D-12). `liveSubjectID` is nil once the
/// draft reads closed, so a Subject that left the graph ends live on the next push.
@MainActor
@Observable
final class EvidenceCardEntryController {
    /// The Observation being typed: the Subject, the Property and the value. Closed when no row is open.
    let draft: PVInlineDraft<ObservationRowValues>
    private(set) var step: EvidenceCardRowStep = .property
    /// The live view that holds the step's control while a row is open.
    @ObservationIgnored private(set) var liveView: EvidenceCardLiveRowView?
    /// Asked to open the New term sheet over the open row's Property.
    @ObservationIgnored var onNewTerm: ((ObservationNewTermDraft) -> Void)?

    @ObservationIgnored let entry: ObservationEntryModel
    @ObservationIgnored private let snapshot: @MainActor () -> EvidenceGraphSnapshot?
    @ObservationIgnored private let selectedCitationID: @MainActor () -> String?
    @ObservationIgnored private let announce: @MainActor (String) -> Void
    /// A close that came mid-save: the row closes when the save ends, with no fresh row.
    @ObservationIgnored private var closeAfterSave = false

    init(
        entry: ObservationEntryModel,
        snapshot: @escaping @MainActor () -> EvidenceGraphSnapshot?,
        selectedCitationID: @escaping @MainActor () -> String?,
        announce: @escaping @MainActor (String) -> Void = { text in
            AccessibilityAnnouncement.post(text, priority: AccessibilityAnnouncement.priority(danger: true))
        }
    ) {
        self.entry = entry
        self.snapshot = snapshot
        self.selectedCitationID = selectedCitationID
        self.announce = announce
        draft = PVInlineDraft<ObservationRowValues>(
            saved: { opened in
                guard let opened, snapshot()?.primary(id: opened.subjectID) != nil else { return nil }
                let propertyID = opened.propertyID
                guard propertyID.isEmpty || entry.vocabulary.property(id: propertyID) != nil else { return nil }
                return ObservationRowValues(subjectID: opened.subjectID, propertyID: propertyID)
            },
            differs: { $0.valueDiffers(from: $1) }
        )
    }

    // MARK: Reading

    /// The Subject whose card holds the open row; nil when none is open or its Subject, or chosen
    /// Property, has left.
    var liveSubjectID: String? {
        draft.isOpen ? draft.value?.subjectID : nil
    }

    /// What the card draws for its open row; nil on any other card.
    func openRow(for subjectID: String) -> EvidenceCardOpenRow? {
        guard liveSubjectID == subjectID, let values = draft.value else { return nil }
        let property = entry.vocabulary.property(id: values.propertyID)
        return EvidenceCardOpenRow(
            step: step,
            propertyLabel: property?.label ?? "",
            editor: step == .value ? property.flatMap { ObservationValueEditor(property: $0) } : nil,
            error: draft.error,
            isSaving: draft.isSaving
        )
    }

    /// The Property options the property step lists: the Subject's, unused first, with no sheet-only one.
    func propertyOptions() -> [PVComboBoxOption] {
        guard let subjectID = draft.value?.subjectID,
              let placed = snapshot()?.primary(id: subjectID) else { return [] }
        let used = Set(placed.observations.map(\.propertyID))
        return entry.vocabulary.rowPropertyOptions(forSubjectID: subjectID, used: used).map {
            PVComboBoxOption(value: $0.id, label: $0.label)
        }
    }

    /// The term options of the chosen Property.
    func termOptions() -> [PVComboBoxOption] {
        guard let propertyID = draft.value?.propertyID else { return [] }
        return entry.vocabulary.termComboOptionsByPropertyID[propertyID] ?? []
    }

    /// The label of the chosen Property, or an empty string.
    var propertyLabel: String {
        draft.value.flatMap { entry.vocabulary.property(id: $0.propertyID)?.label } ?? ""
    }

    /// The row's Subject kind, for the kind-tinted drawer.
    var subjectKind: EvidencePrimaryKind? {
        draft.value.flatMap { snapshot()?.primary(id: $0.subjectID)?.kind }
    }

    /// The open row's Subject's label, for the control's spoken name.
    var subjectLabel: String {
        draft.value.flatMap { snapshot()?.primary(id: $0.subjectID)?.subject.label } ?? ""
    }

    /// Whether the step's control holds something a Return would take on: a kept Property in the
    /// property step, a complete value in the value step.
    var hasProperty: Bool {
        guard let values = draft.value else { return false }
        return !values.propertyID.isEmpty && entry.vocabulary.property(id: values.propertyID) != nil
    }

    var hasValue: Bool {
        draft.value?.isComplete(vocabulary: entry.vocabulary) ?? false
    }

    // MARK: Opening and closing

    /// Opens the row on `subjectID`'s card, property step, closing any other. Does nothing for a
    /// Subject the graph does not show; an open row on the same Subject just takes focus.
    func open(subjectID: String) {
        guard snapshot()?.primary(id: subjectID) != nil else { return }
        if liveSubjectID == subjectID {
            draft.show()
            return
        }
        close()
        closeAfterSave = false
        step = .property
        draft.begin(with: ObservationRowValues(subjectID: subjectID))
        liveView = EvidenceCardLiveRowView(controller: self)
    }

    /// Ends the row, with no question. Mid-save it ends when the save does.
    func close() {
        if draft.isSaving {
            closeAfterSave = true
            return
        }
        end()
    }

    private func end() {
        draft.close()
        liveView?.tearDown()
        liveView = nil
        step = .property
    }

    /// The selection or the armed tool moved: the row stays only on a selection of its own Subject alone.
    func selectionChanged(to selection: GraphCanvasSelection) {
        guard draft.isOpen || draft.isSaving else { return }
        if selection.single != draft.value?.subjectID { close() }
    }

    // MARK: Steps

    /// A Property was picked: the value step on it.
    func choose(propertyID: String) {
        guard var values = draft.value, draft.isOpen, !draft.isSaving else { return }
        values.setProperty(propertyID)
        draft.begin(with: values)
        step = .value
        if entry.vocabulary.property(id: propertyID).flatMap({ ObservationValueEditor(property: $0) }) == .term {
            Task { await entry.warmTerms(for: propertyID) }
        }
        liveView?.stepChanged()
    }

    /// A term was picked: it is the value, and the row saves.
    func chooseTerm(id: String) async {
        guard var values = draft.value, step == .value, !draft.isSaving else { return }
        values.valueFields.valueTermID = id
        draft.current = values
        await submit()
    }

    /// A yes or no was picked: it is the value, and the row saves.
    func chooseBoolean(_ value: Bool) async {
        guard var values = draft.value, step == .value, !draft.isSaving else { return }
        values.valueFields.valueBoolean = value
        draft.current = values
        await submit()
    }

    /// The value step's Escape: back to the property step, Property kept and the value let go.
    func back() {
        guard draft.isOpen, !draft.isSaving, var values = draft.value else { return }
        values.clearValue()
        draft.current = values
        step = .property
        liveView?.stepChanged()
    }

    /// Return, or Escape, in the step's control.
    func handle(_ command: GraphCanvasControlCommand) async {
        guard !draft.isSaving else { return }
        switch step.move(for: command, hasProperty: hasProperty, hasValue: hasValue) {
        case .close: close()
        case .back: back()
        case .forward:
            if let id = draft.value?.propertyID { choose(propertyID: id) }
        case .save: await submit()
        case .none: break
        }
    }

    /// Edits the typed text or number (the value step's control calls this per keystroke).
    func setText(_ text: String, number: Bool) {
        guard var values = draft.value, !draft.isSaving else { return }
        if number {
            values.valueFields.valueIntegerText = text
        } else {
            values.valueFields.valueText = text
        }
        draft.current = values
    }

    // MARK: Saving

    /// Writes the row's Observation on the Citation selected now. With none selected, or a refusal,
    /// the row stays with its error; a save closes it and opens a fresh one on the same Subject.
    func submit() async {
        guard draft.isOpen, step == .value, !draft.isSaving, let subjectID = draft.value?.subjectID else { return }
        guard let citationID = selectedCitationID() else {
            draft.error = L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation)
            announceError()
            return
        }
        let entry = entry
        await draft.save { values in
            switch values.trimmedValue().observation(vocabulary: entry.vocabulary) {
            case .failure(let refusal):
                return .kept(error: refusal.message)
            case .success(let written):
                do {
                    _ = try await entry.addObservations([written], citationID: citationID)
                    return .saved
                } catch is CatalogSavedWithoutRow {
                    return .saved
                } catch {
                    return .kept(error: L10n.Errors.message(for: error))
                }
            }
        }
        if closeAfterSave {
            closeAfterSave = false
            end()
            return
        }
        if draft.isOpen {
            announceError()
            liveView?.stepChanged()
        } else if snapshot()?.primary(id: subjectID) != nil {
            step = .property
            draft.begin(with: ObservationRowValues(subjectID: subjectID))
            liveView?.stepChanged()
        }
    }

    private func announceError() {
        if let error = draft.error { announce(error) }
    }

    // MARK: New term

    /// The sheet's draft for a term added to the chosen Property, the typed `label` in it; nil
    /// when no Property is chosen. Hands it to `onNewTerm`.
    @discardableResult
    func beginNewTerm(label: String) -> ObservationNewTermDraft? {
        guard let propertyID = draft.value?.propertyID, !propertyID.isEmpty, step == .value else { return nil }
        let term = ObservationNewTermDraft(propertyID: propertyID, label: label)
        onNewTerm?(term)
        return term
    }

    /// The sheet made `term`: it is the row's value (not yet saved), shown in the picker.
    func finishNewTerm(_ term: CatalogPropertyTerm) {
        guard var values = draft.value, draft.isOpen else { return }
        values.valueFields.valueTermID = term.id
        draft.current = values
        liveView?.showChosenTerm(id: term.id)
    }

    /// Puts the cursor back in the row's control: after the sheet closes or a dismissed ask.
    func refocus() {
        liveView?.focusControl()
    }
}
