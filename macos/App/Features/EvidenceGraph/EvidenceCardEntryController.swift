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
    /// Bumped each time a new row opens, so the graph can bring the card into view. The fresh
    /// row after a save does not bump it. It follows no typed value.
    private(set) var revealRequest = 0
    /// The live view that holds the step's control while a row is open.
    @ObservationIgnored private(set) var liveView: EvidenceCardLiveRowView?
    /// Asked to open the New term sheet over the open row's Property.
    @ObservationIgnored var onNewTerm: ((ObservationNewTermDraft) -> Void)?

    @ObservationIgnored let entry: ObservationEntryModel
    @ObservationIgnored private let snapshot: @MainActor () -> EvidenceGraphSnapshot?
    @ObservationIgnored private let selectedCitationID: @MainActor () -> String?
    /// The session's name orders, for the saved row's spoken text.
    @ObservationIgnored private let nameOrders: @MainActor () -> NameFormatOrders
    /// Speaks a line; `danger` is a failure, which interrupts, where a result waits its turn.
    @ObservationIgnored private let announce: @MainActor (_ text: String, _ danger: Bool) -> Void
    /// A close that came mid-save: the row closes when the save ends, with no fresh row.
    @ObservationIgnored private var closeAfterSave = false
    /// Add property on another card that came mid-save: it opens when the save ends.
    @ObservationIgnored private var reopenOn: String?

    init(
        entry: ObservationEntryModel,
        snapshot: @escaping @MainActor () -> EvidenceGraphSnapshot?,
        selectedCitationID: @escaping @MainActor () -> String?,
        nameOrders: @escaping @MainActor () -> NameFormatOrders = { NameFormatOrders() },
        announce: @escaping @MainActor (_ text: String, _ danger: Bool) -> Void = { text, danger in
            AccessibilityAnnouncement.post(text, priority: AccessibilityAnnouncement.priority(danger: danger))
        }
    ) {
        self.entry = entry
        self.snapshot = snapshot
        self.selectedCitationID = selectedCitationID
        self.nameOrders = nameOrders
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
    /// Property, has left. Reads what the row opened on, never the typed value, so typing does not
    /// re-run what draws from it.
    var liveSubjectID: String? {
        draft.isOpen ? draft.opened?.subjectID : nil
    }

    /// The open row and its Subject, read once: the graph's document asks this once per build, not
    /// once per card. Like ``liveSubjectID`` it follows the step, the Property, the error and the
    /// save, and not the typed value.
    var liveOpenRow: (subjectID: String, row: EvidenceCardOpenRow)? {
        guard draft.isOpen, let opened = draft.opened else { return nil }
        let row = EvidenceCardOpenRow(
            step: step,
            propertyLabel: entry.vocabulary.property(id: opened.propertyID)?.label ?? "",
            error: draft.error,
            isSaving: draft.isSaving,
            offersNegative: offersNegative
        )
        return (opened.subjectID, row)
    }

    /// The open row keyed by its Subject, read once for however many cards `ids` names: the one
    /// row, on the one card it is on. Empty when no row is open or `ids` lacks its Subject.
    func openRows(for ids: [String]) -> [String: EvidenceCardOpenRow] {
        guard let live = liveOpenRow, ids.contains(live.subjectID) else { return [:] }
        return [live.subjectID: live.row]
    }

    /// How the chosen Property's value is edited; nil before a Property is chosen.
    var editor: ObservationValueEditor? {
        draft.value.flatMap { entry.vocabulary.property(id: $0.propertyID) }.flatMap { ObservationValueEditor(property: $0) }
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

    /// Whether the value step shows the Negative checkbox: the chosen Property takes a negative, by
    /// the rule the composer uses. Reads what the row opened on, so typing does not re-run what
    /// draws from it.
    var offersNegative: Bool {
        guard step == .value, let propertyID = draft.opened?.propertyID else { return false }
        return entry.vocabulary.offersNegative(propertyID: propertyID)
    }

    /// Whether the row is typed as a negative Observation.
    var isNegative: Bool {
        draft.value?.isNegative ?? false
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
            closeAfterSave = false
            reopenOn = nil
            draft.show()
            return
        }
        // Mid-save the old row ends when its save does, and this one opens then.
        if draft.isSaving {
            closeAfterSave = true
            reopenOn = subjectID
            return
        }
        end()
        closeAfterSave = false
        reopenOn = nil
        step = .property
        draft.begin(with: ObservationRowValues(subjectID: subjectID))
        liveView = EvidenceCardLiveRowView(controller: self)
        revealRequest += 1
    }

    /// Ends the row, with no question. Mid-save it ends when the save does.
    func close() {
        reopenOn = nil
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

    /// A Property was picked: the value step on it. A Property other than the draft's starts
    /// positive; the same one (a Return on the kept Property) keeps the polarity, as `back()` does.
    /// From the value step (the row's property field) the same Property changes nothing, and another
    /// keeps a typed text or number when the new Property's editor takes one of the same kind.
    func choose(propertyID: String) {
        guard var values = draft.value, draft.isOpen, !draft.isSaving else { return }
        if step == .value, propertyID == values.propertyID { return }
        let before = values
        let editorBefore = editor
        if propertyID != values.propertyID { values.isNegative = false }
        values.setProperty(propertyID)
        if step == .value, editorBefore == .text || editorBefore == .number,
           entry.vocabulary.property(id: propertyID).flatMap({ ObservationValueEditor(property: $0) }) == editorBefore {
            values.valueFields = before.valueFields
        }
        draft.begin(with: values)
        step = .value
        if editor == .term {
            Task { [weak self] in
                await self?.entry.warmTerms(for: propertyID)
                self?.termsLoaded(for: propertyID)
            }
        }
        liveView?.stepChanged()
    }

    /// The terms of `propertyID` loaded: a row still on that Property's value step lists them.
    private func termsLoaded(for propertyID: String) {
        guard step == .value, draft.value?.propertyID == propertyID else { return }
        liveView?.termsLoaded()
    }

    /// A term was picked: it is the value, held in the draft until a Return saves the row.
    func chooseTerm(id: String) {
        guard var values = draft.value, step == .value, !draft.isSaving else { return }
        values.valueFields.valueTermID = id
        draft.current = values
    }

    /// A yes or no was picked: it is the value, held in the draft until a Return saves the row.
    func chooseBoolean(_ value: Bool) {
        guard var values = draft.value, step == .value, !draft.isSaving else { return }
        values.valueFields.valueBoolean = value
        draft.current = values
    }

    /// The researcher typed over a picked term or yes or no: the pick is let go, so a Return saves
    /// only what the field shows.
    func clearPickedValue() {
        guard var values = draft.value, step == .value, !draft.isSaving else { return }
        guard !values.valueFields.valueTermID.isEmpty || values.valueFields.valueBoolean != nil else { return }
        values.valueFields.valueTermID = ""
        values.valueFields.valueBoolean = nil
        draft.current = values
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

    /// The Negative checkbox was flipped. Ignored while saving, or where the Property takes no negative.
    func setNegative(_ on: Bool) {
        guard var values = draft.value, offersNegative, !draft.isSaving else { return }
        values.isNegative = on
        draft.current = values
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
    /// The start of a write and the saved row are spoken; a failure is spoken as it lands, even when
    /// the row was closed or moved to another card meanwhile.
    func submit() async {
        guard draft.isOpen, step == .value, !draft.isSaving, let subjectID = draft.value?.subjectID else { return }
        guard let citationID = selectedCitationID() else {
            draft.error = L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation)
            announceError()
            return
        }
        let entry = entry
        var spoken: String?
        let announce = announce
        let orders = nameOrders()
        await draft.save { values in
            switch values.trimmedValue().observation(vocabulary: entry.vocabulary) {
            case .failure(let refusal):
                return .kept(error: refusal.message)
            case .success(let written):
                announce(L10n.string(L10n.EvidenceGraph.rowSaving), false)
                do {
                    let saved = try await entry.addObservations([written], citationID: citationID)
                    spoken = saved.first.map { EvidenceCardRowLayout.spoken(for: $0, orders: orders) }
                        ?? Self.propertyLabel(values.propertyID, vocabulary: entry.vocabulary)
                    return .saved
                } catch is CatalogSavedWithoutRow {
                    spoken = Self.propertyLabel(values.propertyID, vocabulary: entry.vocabulary)
                    return .saved
                } catch {
                    return .kept(error: L10n.Errors.message(for: error))
                }
            }
        }
        if let spoken { announce(spoken, false) }
        if closeAfterSave {
            closeAfterSave = false
            announceError()
            let next = reopenOn
            end()
            if let next { open(subjectID: next) }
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

    private static func propertyLabel(_ propertyID: String, vocabulary: ObservationVocabulary) -> String {
        vocabulary.property(id: propertyID)?.label ?? ""
    }

    private func announceError() {
        if let error = draft.error { announce(error, true) }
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
