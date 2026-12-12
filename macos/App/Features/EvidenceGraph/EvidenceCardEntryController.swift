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
    let draft: PVInlineDraft<EvidenceCardRowDraft>
    private(set) var step: EvidenceCardRowStep = .property
    /// Bumped each time a new row opens, so the graph can bring the card into view. The fresh
    /// row after a save does not bump it. It follows no typed value.
    private(set) var revealRequest = 0
    /// The live view that holds the step's control while a row is open.
    @ObservationIgnored private(set) var liveView: EvidenceCardLiveRowView?
    /// Asked to open the New term sheet over the open row's Property.
    @ObservationIgnored var onNewTerm: ((ObservationNewTermDraft) -> Void)?
    /// Asked to open the value sheet when the value step starts on a name, a date or a picture.
    @ObservationIgnored var onValueSheet: ((EvidenceCardValueSheet) -> Void)?

    @ObservationIgnored let entry: ObservationEntryModel
    @ObservationIgnored private let snapshot: @MainActor () -> EvidenceGraphSnapshot?
    @ObservationIgnored private let selectedCitationID: @MainActor () -> String?
    /// What the selected Citation's file takes, which decides whether a picture Property is listed.
    @ObservationIgnored private let selectedCapabilities: @MainActor () -> ArtifactLocatorCapabilities
    /// The picture sheet's drawing while it shows; nil otherwise. A picture row saves through it.
    @ObservationIgnored private let pictureDrawing: @MainActor () -> DepictionDrawing?
    /// The session's name orders, for the saved row's spoken text.
    @ObservationIgnored private let nameOrders: @MainActor () -> NameFormatOrders
    /// Speaks a line; `danger` is a failure, which interrupts, where a result waits its turn.
    @ObservationIgnored private let announce: @MainActor (_ text: String, _ danger: Bool) -> Void
    /// A close that came mid-save: the row closes when the save ends, with no fresh row.
    @ObservationIgnored private var closeAfterSave = false
    /// A row on another card, or another row, that came mid-save: it opens when the save ends.
    @ObservationIgnored private var reopenOn: EvidenceCardRowTarget?

    init(
        entry: ObservationEntryModel,
        snapshot: @escaping @MainActor () -> EvidenceGraphSnapshot?,
        selectedCitationID: @escaping @MainActor () -> String?,
        selectedCapabilities: @escaping @MainActor () -> ArtifactLocatorCapabilities = { .none },
        pictureDrawing: @escaping @MainActor () -> DepictionDrawing? = { nil },
        nameOrders: @escaping @MainActor () -> NameFormatOrders = { NameFormatOrders() },
        announce: @escaping @MainActor (_ text: String, _ danger: Bool) -> Void = { text, danger in
            AccessibilityAnnouncement.post(text, priority: AccessibilityAnnouncement.priority(danger: danger))
        }
    ) {
        self.entry = entry
        self.snapshot = snapshot
        self.selectedCitationID = selectedCitationID
        self.selectedCapabilities = selectedCapabilities
        self.pictureDrawing = pictureDrawing
        self.nameOrders = nameOrders
        self.announce = announce
        draft = PVInlineDraft<EvidenceCardRowDraft>(
            saved: { opened in
                guard let opened, snapshot()?.primary(id: opened.target.subjectID) != nil else { return nil }
                switch opened.target {
                case .add(let subjectID):
                    let propertyID = opened.values.propertyID
                    guard propertyID.isEmpty || entry.vocabulary.property(id: propertyID) != nil else { return nil }
                    return Self.newRow(subjectID: subjectID, propertyID: propertyID)
                case .edit(let observationID, let subjectID):
                    guard let saved = Self.savedObservation(observationID, subjectID: subjectID, in: snapshot()),
                          entry.vocabulary.property(id: saved.propertyID) != nil else { return nil }
                    return EvidenceCardRowDraft(target: opened.target, values: ObservationRowValues(saved: saved))
                }
            },
            differs: { typed, saved in
                switch typed.target {
                case .add: typed.values.valueDiffers(from: saved.values)
                case .edit: typed.values.differsAsEdit(from: saved.values)
                }
            }
        )
    }

    // MARK: Reading

    /// A new row's empty draft on `subjectID`, on `propertyID` when one is kept.
    private static func newRow(subjectID: String, propertyID: String = "") -> EvidenceCardRowDraft {
        EvidenceCardRowDraft(
            target: .add(subjectID: subjectID), values: ObservationRowValues(subjectID: subjectID, propertyID: propertyID)
        )
    }

    /// The row on a primary card only: the open row's scope (a bridge's rows open in the composer).
    private static func savedObservation(
        _ observationID: String, subjectID: String, in snapshot: EvidenceGraphSnapshot?
    ) -> CatalogObservation? {
        guard snapshot?.primary(id: subjectID) != nil else { return nil }
        return snapshot?.savedRow(observationID, onCard: subjectID)
    }

    /// The saved Observation `observationID` on the graph's card for `subjectID`; nil when either is gone.
    func savedObservation(_ observationID: String, subjectID: String) -> CatalogObservation? {
        Self.savedObservation(observationID, subjectID: subjectID, in: snapshot())
    }

    /// The Subject whose card holds the open row; nil when none is open or its Subject, or chosen
    /// Property, has left. Reads what the row opened on, never the typed value, so typing does not
    /// re-run what draws from it.
    var liveSubjectID: String? {
        draft.isOpen ? draft.opened?.target.subjectID : nil
    }

    /// The saved Observation the open row edits; nil when none is open or the open row is a new one.
    var editingObservationID: String? {
        guard draft.isOpen, case .edit(let observationID, _)? = draft.opened?.target else { return nil }
        return observationID
    }

    /// The open row and its Subject, read once: the graph's document asks this once per build, not
    /// once per card. Like ``liveSubjectID`` it follows the step, the Property, the error and the
    /// save, and not the typed value.
    var liveOpenRow: (subjectID: String, row: EvidenceCardOpenRow)? {
        guard draft.isOpen, let opened = draft.opened else { return nil }
        // Read from what the row opened on: another `isOpen` would be another read of the graph.
        let inSheet = isInSheet
        var observationID: String?
        var savedValue: EvidenceCardOpenRow.SavedValue?
        if case .edit(let id, let subjectID) = opened.target {
            observationID = id
            // Read only for the value the sheet edits: the row paints it in place of a field.
            if inSheet {
                savedValue = savedObservation(id, subjectID: subjectID).map { saved in
                    if let relPath = EvidenceCardRowLayout.likenessRelPath(saved) { return .likeness(relPath: relPath) }
                    return .text(ObservationValueDisplay.string(for: saved, orders: nameOrders()))
                }
            }
        }
        let row = EvidenceCardOpenRow(
            step: step,
            propertyLabel: entry.vocabulary.property(id: opened.values.propertyID)?.label ?? "",
            // The sheet shows the error and has the Negative checkbox, so the row shows neither.
            error: inSheet ? nil : draft.error,
            isSaving: draft.isSaving,
            offersNegative: offersNegative && !inSheet,
            observationID: observationID,
            inSheet: inSheet,
            savedValue: savedValue
        )
        return (opened.target.subjectID, row)
    }

    /// The open row keyed by its Subject, read once for however many cards `ids` names: the one
    /// row, on the one card it is on. Empty when no row is open or `ids` lacks its Subject.
    func openRows(for ids: [String]) -> [String: EvidenceCardOpenRow] {
        guard let live = liveOpenRow, ids.contains(live.subjectID) else { return [:] }
        return [live.subjectID: live.row]
    }

    /// Whether the value step's value is edited in the sheet over the graph, so the open row has no
    /// control of its own.
    var isInSheet: Bool { valueSheet != nil && step == .value }

    /// How the chosen Property's value is edited; nil before a Property is chosen.
    var editor: ObservationValueEditor? {
        draft.value.flatMap { entry.vocabulary.property(id: $0.values.propertyID) }.flatMap { ObservationValueEditor(property: $0) }
    }

    /// The sheet that edits the chosen Property's value; nil when the row edits it in place. Reads
    /// what the row opened on, never the typed value, so typing does not re-run what draws from it.
    var valueSheet: ObservationValueSheet? {
        guard let propertyID = draft.opened?.values.propertyID,
              let property = entry.vocabulary.property(id: propertyID),
              case .sheet(let kind)? = ObservationValueEditor(property: property) else { return nil }
        return kind
    }

    /// The ids among the Property options whose value a sheet edits, which the list marks.
    func sheetPropertyIDs() -> Set<String> {
        Set(propertyOptions().map(\.value).filter { id in
            entry.vocabulary.property(id: id).flatMap { ObservationValueEditor(property: $0) }?.editsInline == false
        })
    }

    /// The Property options the property step lists: the Subject's, unused first; a picture only
    /// where the selected Citation's file takes a region.
    func propertyOptions() -> [PVComboBoxOption] {
        guard let subjectID = draft.value?.target.subjectID,
              let placed = snapshot()?.primary(id: subjectID) else { return [] }
        let used = Set(placed.observations.map(\.propertyID))
        return entry.vocabulary.propertyOptions(
            forSubjectID: subjectID, capabilities: selectedCapabilities(), used: used
        ).map {
            PVComboBoxOption(value: $0.id, label: $0.label)
        }
    }

    /// The term options of the chosen Property.
    func termOptions() -> [PVComboBoxOption] {
        guard let propertyID = draft.value?.values.propertyID else { return [] }
        return entry.vocabulary.termComboOptionsByPropertyID[propertyID] ?? []
    }

    /// Whether the value step shows the Negative checkbox: the chosen Property takes a negative, by
    /// the rule the composer uses. Reads what the row opened on, so typing does not re-run what
    /// draws from it.
    var offersNegative: Bool {
        guard step == .value, let propertyID = draft.opened?.values.propertyID else { return false }
        return entry.vocabulary.offersNegative(propertyID: propertyID)
    }

    /// Whether the row is typed as a negative Observation.
    var isNegative: Bool {
        draft.value?.values.isNegative ?? false
    }

    /// The label of the chosen Property, or an empty string.
    var propertyLabel: String {
        draft.value.flatMap { entry.vocabulary.property(id: $0.values.propertyID)?.label } ?? ""
    }

    /// The row's Subject kind, for the kind-tinted drawer.
    var subjectKind: EvidencePrimaryKind? {
        draft.value.flatMap { snapshot()?.primary(id: $0.target.subjectID)?.kind }
    }

    /// The open row's Subject's label, for the control's spoken name.
    var subjectLabel: String {
        draft.value.flatMap { snapshot()?.primary(id: $0.target.subjectID)?.subject.label } ?? ""
    }

    /// Whether the step's control holds something a Return would take on: a kept Property in the
    /// property step, a complete value in the value step.
    var hasProperty: Bool {
        guard let values = draft.value?.values else { return false }
        return !values.propertyID.isEmpty && entry.vocabulary.property(id: values.propertyID) != nil
    }

    var hasValue: Bool {
        draft.value?.values.isComplete(vocabulary: entry.vocabulary) ?? false
    }

    // MARK: Opening and closing

    /// Opens the row on `target`, closing any other: a new row on a Subject's card in the property
    /// step, or an edit of a saved row in the value step on its saved values (a name, a date or a
    /// picture asks for its sheet). Nothing opens, and this is false, for a Subject the graph does
    /// not show or an edit of a row that is gone or whose Property is unknown.
    /// The row already open on `target` just takes focus; mid-save the old row ends when its save
    /// does, and this one opens then.
    @discardableResult
    func open(_ target: EvidenceCardRowTarget) -> Bool {
        let opening: EvidenceCardRowDraft
        switch start(of: target) {
        case .refused: return false
        case .row(let row): opening = row
        }
        if draft.isOpen, draft.opened?.target == target {
            closeAfterSave = false
            reopenOn = nil
            draft.show()
            return true
        }
        if draft.isSaving {
            closeAfterSave = true
            reopenOn = target
            return true
        }
        end()
        closeAfterSave = false
        reopenOn = nil
        step = .property
        draft.begin(with: opening)
        if case .edit = target { enterValueStep(propertyID: opening.values.propertyID) }
        liveView = EvidenceCardLiveRowView(controller: self)
        revealRequest += 1
        return true
    }

    /// What a row on `target` opens with, or that it cannot open.
    private func start(of target: EvidenceCardRowTarget) -> EvidenceCardRowStart {
        guard snapshot()?.primary(id: target.subjectID) != nil else { return .refused }
        switch target {
        case .add(let subjectID):
            return .row(Self.newRow(subjectID: subjectID))
        case .edit(let observationID, let subjectID):
            guard let saved = savedObservation(observationID, subjectID: subjectID),
                  let property = entry.vocabulary.property(id: saved.propertyID),
                  ObservationValueEditor(property: property) != nil
            else { return .refused }
            return .row(EvidenceCardRowDraft(target: target, values: ObservationRowValues(saved: saved)))
        }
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
        if selection.single != draft.value?.target.subjectID { close() }
    }

    // MARK: Steps

    /// A Property was picked: the value step on it. A Property other than the draft's starts
    /// positive; the same one (a Return on the kept Property) keeps the polarity, as `back()` does.
    func choose(propertyID: String) {
        guard var row = draft.value, draft.isOpen, !draft.isSaving else { return }
        if propertyID != row.values.propertyID { row.values.isNegative = false }
        row.values.setProperty(propertyID)
        draft.begin(with: row)
        enterValueStep(propertyID: propertyID)
        liveView?.stepChanged()
    }

    /// The value step on `propertyID`: a name, a date or a picture asks for its sheet, and a term Property's
    /// terms load, and the row lists them when they land.
    private func enterValueStep(propertyID: String) {
        step = .value
        if let kind = valueSheet, let target = draft.opened?.target {
            onValueSheet?(EvidenceCardValueSheet(target: target, propertyID: propertyID, kind: kind))
        }
        if editor == .term {
            Task { [weak self] in
                await self?.entry.warmTerms(for: propertyID)
                self?.termsLoaded(for: propertyID)
            }
        }
    }

    /// The terms of `propertyID` loaded: a row still on that Property's value step lists them.
    private func termsLoaded(for propertyID: String) {
        guard step == .value, draft.value?.values.propertyID == propertyID else { return }
        liveView?.termsLoaded()
    }

    /// A term was picked: it is the value, held in the draft until a Return saves the row.
    func chooseTerm(id: String) {
        guard var row = draft.value, step == .value, !draft.isSaving else { return }
        row.values.valueFields.valueTermID = id
        draft.current = row
    }

    /// A yes or no was picked: it is the value, held in the draft until a Return saves the row.
    func chooseBoolean(_ value: Bool) {
        guard var row = draft.value, step == .value, !draft.isSaving else { return }
        row.values.valueFields.valueBoolean = value
        draft.current = row
    }

    /// The researcher typed over a picked term or yes or no: the pick is let go, so a Return saves
    /// only what the field shows.
    func clearPickedValue() {
        guard var row = draft.value, step == .value, !draft.isSaving else { return }
        guard !row.values.valueFields.valueTermID.isEmpty || row.values.valueFields.valueBoolean != nil else { return }
        row.values.valueFields.valueTermID = ""
        row.values.valueFields.valueBoolean = nil
        draft.current = row
    }

    /// The value step's Escape: back to the property step, Property kept and the value let go.
    func back() {
        guard draft.isOpen, !draft.isSaving, var row = draft.value else { return }
        row.values.clearValue()
        draft.current = row
        step = .property
        liveView?.stepChanged()
    }

    /// Return, or Escape, in the step's control, or the value sheet's Save and Cancel. True when the
    /// row is done with what the sheet showed: it closed, went back, or saved (``submit()``); false
    /// when the key did nothing, or the row stays with its error or is saving.
    @discardableResult
    func handle(_ command: GraphCanvasControlCommand) async -> Bool {
        guard !draft.isSaving else { return false }
        let move = move(for: command)
        if move == .save { return await submit() }
        return perform(move)
    }

    /// The value sheet's Cancel and Escape: ``handle(_:)``'s `.cancel`, which needs no write, so no
    /// await. True when the row went back to its property step or closed.
    @discardableResult
    func cancelValueSheet() -> Bool {
        guard !draft.isSaving else { return false }
        return perform(move(for: .cancel))
    }

    private func move(for command: GraphCanvasControlCommand) -> EvidenceCardRowMove {
        step.move(
            for: command, hasProperty: hasProperty, hasValue: hasValue, isEditing: editingObservationID != nil
        )
    }

    /// Does a move that writes nothing; true when it did something.
    private func perform(_ move: EvidenceCardRowMove) -> Bool {
        switch move {
        case .close:
            close()
            return true
        case .back:
            back()
            return true
        case .forward:
            if let id = draft.value?.values.propertyID { choose(propertyID: id) }
            return true
        case .save, .none:
            return false
        }
    }

    /// The Negative checkbox was flipped. Ignored while saving, or where the Property takes no negative.
    func setNegative(_ on: Bool) {
        guard var row = draft.value, offersNegative, !draft.isSaving else { return }
        row.values.isNegative = on
        draft.current = row
    }

    /// The value sheet's name. Ignored while saving.
    func setName(_ name: NameValueDraft) {
        guard var row = draft.value, !draft.isSaving else { return }
        row.values.valueFields.nameDraft = name
        draft.current = row
    }

    /// The value sheet's date. Ignored while saving.
    func setDate(_ date: DateValueDraft) {
        guard var row = draft.value, !draft.isSaving else { return }
        row.values.valueFields.dateDraft = date
        draft.current = row
    }

    /// The picture sheet's drawn region. Ignored while saving.
    func setPicture(_ picture: DepictionValueDraft) {
        guard var row = draft.value, !draft.isSaving else { return }
        row.values.valueFields.depictionDraft = picture
        draft.current = row
    }

    /// The value sheet cannot open for the chosen Property: the row goes back to its property step,
    /// the Property kept, and shows `message` in its error panel until the researcher types.
    func refuseSheet(_ message: String) {
        back()
        draft.error = message
        liveView?.syncMessage()
        announceError()
    }

    /// The researcher typed in the property step: a refusal's message goes.
    func clearError() {
        guard draft.error != nil, !draft.isSaving else { return }
        draft.error = nil
        liveView?.syncMessage()
    }

    /// Edits the typed text or number (the value step's control calls this per keystroke).
    func setText(_ text: String, number: Bool) {
        guard var row = draft.value, !draft.isSaving else { return }
        if number {
            row.values.valueFields.valueIntegerText = text
        } else {
            row.values.valueFields.valueText = text
        }
        draft.current = row
    }

    // MARK: Saving

    /// Saves the row: a new row writes its Observation on the Citation selected now and opens a
    /// fresh row on the same Subject; an edit writes the saved Observation on its own Citation and
    /// closes. With no Citation selected for a new row, or a refusal, the row stays with its error.
    /// The start of a write and the saved row are spoken; a failure is spoken as it lands, even when
    /// the row was closed or moved to another card meanwhile. True when the row is done with what
    /// the sheet showed: it saved, an unchanged edit closed, or a close that came mid-save ended it;
    /// false when the save was refused or failed (the row stays with its error) or none could start.
    @discardableResult
    func submit() async -> Bool {
        guard draft.isOpen, step == .value, !draft.isSaving, let target = draft.value?.target else { return false }
        var spoken: String?
        switch target {
        case .add(let subjectID):
            spoken = await submitAdd(subjectID: subjectID)
        case .edit(let observationID, let subjectID):
            spoken = await submitEdit(observationID: observationID, subjectID: subjectID)
        }
        if let spoken { announce(spoken, false) }
        if closeAfterSave {
            closeAfterSave = false
            announceError()
            let next = reopenOn
            end()
            if let next { open(next) }
            return true
        }
        if draft.isOpen {
            announceError()
            liveView?.stepChanged()
            return false
        } else if case .add(let subjectID) = target, snapshot()?.primary(id: subjectID) != nil {
            step = .property
            draft.begin(with: Self.newRow(subjectID: subjectID))
            liveView?.stepChanged()
        } else if case .edit = target {
            // A saved edit closes with no fresh row.
            end()
        }
        return true
    }

    /// Writes a new row's Observation on the selected Citation; the row it spoke, if it saved. A
    /// picture is cut and sent through the picture sheet's drawing.
    private func submitAdd(subjectID: String) async -> String? {
        guard let citationID = selectedCitationID() else {
            draft.error = L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation)
            announceError()
            return nil
        }
        let entry = entry
        let picture = pictureToSave
        let drawing = pictureDrawing()
        return await saveRow(
            build: { $0.trimmedValue().observation(vocabulary: entry.vocabulary) },
            write: { observation in
                guard let picture else { return try await entry.addObservations([observation], citationID: citationID).first }
                guard let drawing else { throw PictureDrawingMissing() }
                return try await drawing.withSaveInput(for: picture) { input in
                    var withImage = observation
                    withImage.depiction = input
                    return try await entry.addObservations([withImage], citationID: citationID).first
                }
            }
        )
    }

    /// Writes an edit onto the saved Observation's own Citation: what was typed over what is saved.
    /// An edit that changed nothing closes with no write. The row it spoke, if it saved. A redrawn
    /// picture is cut and sent; a picture left as it was sends none.
    private func submitEdit(observationID: String, subjectID: String) async -> String? {
        guard let saved = savedObservation(observationID, subjectID: subjectID), draft.isDirty else {
            end()
            return nil
        }
        let entry = entry
        let picture = pictureToSave.flatMap {
            $0.isRedrawn(from: DepictionValueDraft(from: saved)) ? $0 : nil
        }
        let drawing = pictureDrawing()
        return await saveRow(
            build: {
                $0.trimmedValue().updated(
                    id: saved.id, ref: saved.ref, citationID: saved.citationID, vocabulary: entry.vocabulary
                )
            },
            write: { observation in
                guard let picture else { return try await entry.updateObservation(observation) }
                guard let drawing else { throw PictureDrawingMissing() }
                return try await drawing.withSaveInput(for: picture) { input in
                    try await entry.updateObservation(observation, depictionInput: input)
                }
            }
        )
    }

    /// The open row's drawn picture; nil when its Property is not a picture. Taken before the save
    /// starts, as the draft is the one owner of what the sheet drew.
    private var pictureToSave: DepictionValueDraft? {
        guard let row = draft.value, entry.vocabulary.isDepiction(propertyID: row.values.propertyID) else { return nil }
        return row.values.valueFields.depictionDraft
    }

    /// The save both rows share: `build` makes what is written from the typed values (a refusal
    /// keeps the row with its message), `write` writes it and returns the saved row. The start of the
    /// write is announced. A write that saved but could not read its row back still counts as saved.
    /// The row it spoke, if it saved.
    private func saveRow<Written>(
        build: @escaping (ObservationRowValues) -> Result<Written, ObservationEntryRefusal>,
        write: @escaping (Written) async throws -> CatalogObservation?
    ) async -> String? {
        let vocabulary = entry.vocabulary
        let announce = announce
        let orders = nameOrders()
        var spoken: String?
        await draft.save { row in
            switch build(row.values) {
            case .failure(let refusal):
                return .kept(error: refusal.message)
            case .success(let written):
                announce(L10n.string(L10n.EvidenceGraph.rowSaving), false)
                let label = Self.propertyLabel(row.values.propertyID, vocabulary: vocabulary)
                do {
                    let saved = try await write(written)
                    spoken = saved.map { EvidenceCardRowLayout.spoken(for: $0, orders: orders) } ?? label
                    return .saved
                } catch is CatalogSavedWithoutRow {
                    spoken = label
                    return .saved
                } catch is DepictionRenderFailed {
                    return .kept(error: L10n.string(L10n.CitationComposer.depictionRenderFailed))
                } catch is PictureDrawingMissing {
                    return .kept(error: L10n.string(L10n.CitationComposer.observationSaveFailed))
                } catch {
                    return .kept(error: L10n.Errors.message(for: error))
                }
            }
        }
        return spoken
    }

    private static func propertyLabel(_ propertyID: String, vocabulary: ObservationVocabulary) -> String {
        vocabulary.property(id: propertyID)?.label ?? ""
    }

    private func announceError() {
        // A value sheet's callout speaks its own error.
        if !isInSheet, let error = draft.error { announce(error, true) }
    }

    // MARK: New term

    /// The sheet's draft for a term added to the chosen Property, the typed `label` in it; nil
    /// when no Property is chosen. Hands it to `onNewTerm`.
    @discardableResult
    func beginNewTerm(label: String) -> ObservationNewTermDraft? {
        guard let propertyID = draft.value?.values.propertyID, !propertyID.isEmpty, step == .value else { return nil }
        let term = ObservationNewTermDraft(propertyID: propertyID, label: label)
        onNewTerm?(term)
        return term
    }

    /// The sheet made `term`: it is the row's value (not yet saved), shown in the picker.
    func finishNewTerm(_ term: CatalogPropertyTerm) {
        guard var row = draft.value, draft.isOpen else { return }
        row.values.valueFields.valueTermID = term.id
        draft.current = row
        liveView?.showChosenTerm(id: term.id)
    }

    /// Puts the cursor back in the row's control: after the sheet closes or a dismissed ask.
    func refocus() {
        liveView?.focusControl()
    }
}

/// A picture row saved with no picture sheet to cut its image from.
private struct PictureDrawingMissing: Error {}

/// What a row opens with, or that it cannot open.
private enum EvidenceCardRowStart {
    case row(EvidenceCardRowDraft)
    case refused
}
