import Foundation
import Observation

/// The row a researcher fills to add a field to a board: the picked field, the typed value,
/// and the refusal under the value.
struct MetadataBoardAddRow: Equatable {
    var fieldID = ""
    var value = ""
    var error: String?
    /// The label of the field the row had picked when a reload put it on the board
    /// (a change of the Source's type suggested it); the row says so until a field is picked again.
    var takenFieldLabel: String?
}

/// What a board's Add reports to the add row that asked: written, refused by the
/// engine with a message for the value field, or failed with the host showing it.
enum MetadataBoardAddResult {
    case saved
    case invalid(String)
    case failed
}

/// What a row menu's mark choice did, so the view can place focus and open the confirm.
enum MetadataBoardValueMarkOutcome: Equatable {
    /// Marking the value unknown removes text on a host that asks first: nothing was written.
    case confirm
    /// The host took the write.
    case wrote
    /// Supplied waits for the text it marks: on an empty row, its input; on an inherited or an
    /// unknown row, the row's edit, now open.
    case waits
    /// Nothing to do: the choice is the row's shown mark, or a write is in flight.
    case unchanged
    /// The write failed, and the host showed why.
    case failed
}

/// One owner's metadata rows (saved values + type suggestions), over the host
/// that holds the rows and runs the writes.
@MainActor
@Observable
final class MetadataBoardModel {
    /// Edit buffers keyed by field id.
    var drafts: [String: String] = [:]
    /// Saved row currently in explicit edit mode (one at a time).
    var editingFieldID: String?
    private(set) var savingFieldID: String?
    /// Inline value error after `sourcemetadata.invalid`, from a row's own save or the owner's write
    /// (`showRefusal`); cleared on next edit.
    var fieldError: String?
    var fieldErrorID: String?
    /// The add row; nil is closed. Kept across `resetDrafts`.
    var addRow: MetadataBoardAddRow?
    private(set) var isSavingAddRow = false
    /// Fields whose open buffer (a row in edit, a suggestion's text) differs from its starting
    /// text. The views report each flip through `setTyped`; the buffers stay view-local.
    private(set) var typedFieldIDs: Set<String> = []
    /// A Supplied mark waiting for the text it marks, keyed by field id. Nothing is written until
    /// the row's Save, which sends the mark with the text. A wait alone is not unconfirmed input.
    private(set) var markDrafts: [String: CatalogValueMark] = [:]

    /// The rows and the owner's writes; `MetadataBoardDialogs` reads it for the clear confirm.
    let host: any MetadataBoardHost

    /// The reorder writes in flight, with the rows before the first of them and the order the
    /// newest move shows.
    @ObservationIgnored private let reorders = OrderedWrites<([CatalogMetadataEntry], CatalogWriteEffects)>()
    @ObservationIgnored private var reorderBase: [CatalogMetadataEntry] = []
    @ObservationIgnored private var newestOrder: [CatalogMetadataEntry] = []

    init(host: any MetadataBoardHost) {
        self.host = host
    }

    var entries: [CatalogMetadataEntry] { host.entries }

    /// Saved values only — drag-reorderable in the Metadata section.
    var saved: [CatalogMetadataEntry] {
        entries.filter(\.hasValue)
    }

    /// Every row without a value, a type's suggestion or a field the formats read — separate from
    /// the reorderable list, and drawn as the empty-row group.
    var suggested: [CatalogMetadataEntry] {
        entries.filter { !$0.hasValue }
    }

    var fieldComboOptions: [PVComboBoxOption] {
        let used = Set(entries.map(\.field.id))
        return host.fields
            .filter { !used.contains($0.id) }
            .map { PVComboBoxOption(value: $0.id, label: $0.label, subtext: $0.key) }
    }

    /// Seeds edit buffers for saved values and drops buffers for rows that no
    /// longer exist (dismissed suggestions). Also exits any open edit mode. An open add row stays;
    /// a field it picked that the rows now hold is cleared from it, and its value stays.
    func resetDrafts() {
        if let editing = editingFieldID { markDrafts[editing] = nil }
        editingFieldID = nil
        fieldError = nil
        fieldErrorID = nil
        syncDrafts()
        let onBoard = Set(entries.map(\.field.id))
        typedFieldIDs.formIntersection(onBoard)
        if let picked = addRow?.fieldID, let taken = entries.first(where: { $0.field.id == picked }) {
            addRow?.fieldID = ""
            addRow?.takenFieldLabel = taken.field.label
        }
    }

    /// A view reports that its open buffer for `fieldID` now differs from its starting text, or no longer does.
    func setTyped(_ typed: Bool, fieldID: String) {
        guard typed != typedFieldIDs.contains(fieldID) else { return }
        if typed { typedFieldIDs.insert(fieldID) } else { typedFieldIDs.remove(fieldID) }
    }

    /// True when text is typed and not yet confirmed: an open buffer, or an add row with a picked
    /// field or a value with text.
    var hasUnconfirmedInput: Bool {
        if !typedFieldIDs.isEmpty { return true }
        guard let row = addRow else { return false }
        return !row.fieldID.isEmpty
            || !row.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The Save-stopping message while text is typed and not yet confirmed, else nil: a form that
    /// holds this board shows it and writes nothing.
    var unconfirmedInputMessage: String? {
        hasUnconfirmedInput ? L10n.string(L10n.Sources.metadataFinishOpenField) : nil
    }

    /// What a draft form's dirty flag reads: a changed draft, or text not yet confirmed into it.
    var hasUnsavedChanges: Bool { host.isChanged || hasUnconfirmedInput }

    /// Resets only when the rows the workspace holds differ from the rows the
    /// board showed, so a reload or patch that carries the board's own rows
    /// keeps an edit begun since.
    func resetIfChanged(from old: [CatalogMetadataEntry]?, to new: [CatalogMetadataEntry]?) {
        if old != new { resetDrafts() }
    }

    /// A draft host's owner wrote `rows` (what the engine stored, with the marks it settled): the
    /// host shows them, and the board's buffers read them. The path for rows a write stored, which
    /// move the baseline the host measures changes from; `rereadRows(on:)` is the path for rows a
    /// re-read brings. Either way the buffers never keep the text a row held before.
    func markSaved(_ rows: [CatalogMetadataEntry], on host: MetadataDraftHost) {
        host.markSaved(rows)
        syncDrafts()
    }

    /// Asks the draft host for the engine's rows for its draft (a type change the board follows) and
    /// resets the buffers when they land, as a Source page's type change does. The baseline stays.
    func rereadRows(on host: MetadataDraftHost) async {
        host.onRowsReplaced = { [weak self] in self?.resetDrafts() }
        await host.rereadRows()
    }

    private func syncDrafts() {
        for e in entries where drafts[e.field.id] == nil || e.hasValue {
            drafts[e.field.id] = e.valueText
        }
        let ids = Set(entries.map(\.field.id))
        drafts = drafts.filter { ids.contains($0.key) }
        markDrafts = markDrafts.filter { ids.contains($0.key) }
    }

    /// The row holding a saved value for `fieldID`; nil for an empty suggestion or no row.
    func savedEntry(fieldID: String) -> CatalogMetadataEntry? {
        entries.first { $0.field.id == fieldID && $0.hasValue }
    }

    // MARK: Row edit

    /// Opens the row's inline edit: a saved value's, or an empty one for the value the row inherits.
    func beginEdit(fieldID: String) {
        guard let entry = entries.first(where: { $0.field.id == fieldID && ($0.hasValue || $0.inherited != nil) })
        else { return }
        // One inner edit at a time: the add row closes, as its ✕ would.
        closeAddRow()
        if let current = editingFieldID, current != fieldID {
            cancelEdit()
        }
        drafts[fieldID] = entry.valueText
        editingFieldID = fieldID
        if fieldErrorID == fieldID {
            fieldError = nil
            fieldErrorID = nil
        }
    }

    func cancelEdit() {
        guard let fieldID = editingFieldID else { return }
        guard savingFieldID == nil else { return }
        if let entry = entries.first(where: { $0.field.id == fieldID }) {
            drafts[fieldID] = entry.valueText
        }
        typedFieldIDs.remove(fieldID)
        markDrafts[fieldID] = nil
        editingFieldID = nil
        if fieldErrorID == fieldID {
            fieldError = nil
            fieldErrorID = nil
        }
    }

    func save(fieldID: String) async {
        guard let entry = entries.first(where: { $0.field.id == fieldID }) else { return }
        guard savingFieldID == nil else { return }
        let value = (drafts[fieldID] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if entry.hasValue, value == entry.valueText {
            if editingFieldID == fieldID {
                editingFieldID = nil
            }
            return
        }
        _ = await write(fieldID: fieldID, valueText: value, mark: markDrafts[fieldID] ?? entry.mark)
    }

    /// Asks a clear of a value: with no value for `fieldID`, false; on a host that confirms, true and
    /// nothing is written (the caller opens its confirm); otherwise clears at once and answers false.
    func requestClear(fieldID: String) async -> Bool {
        guard savedEntry(fieldID: fieldID) != nil else { return false }
        if host.confirmsClear { return true }
        _ = await clear(fieldID: fieldID)
        return false
    }

    /// Clears a saved value. True when it was cleared.
    func clear(fieldID: String) async -> Bool {
        guard savingFieldID == nil else { return false }
        savingFieldID = fieldID
        defer { savingFieldID = nil }
        host.clearFailure()
        do {
            let (updated, effects) = try await host.clear(fieldID: fieldID)
            host.entries = updated
            drafts[fieldID] = ""
            typedFieldIDs.remove(fieldID)
            markDrafts[fieldID] = nil
            if editingFieldID == fieldID {
                editingFieldID = nil
            }
            host.didWrite(effects)
            syncDrafts()
            return true
        } catch {
            report(error)
            return false
        }
    }

    // MARK: Value marks

    /// The mark a row shows: its waiting Supplied, else its own value's mark. An inherited value's
    /// mark is the Source's and reads in the row's text; this row's own value has none.
    func shownValueMark(fieldID: String) -> CatalogValueMark? {
        markDrafts[fieldID] ?? entries.first { $0.field.id == fieldID }?.mark
    }

    /// True when the saved row draws the list-below mark: the engine flagged it
    /// (`listBelow`) and it is not being edited.
    func showsListBelow(_ entry: CatalogMetadataEntry) -> Bool {
        entry.listBelow && entry.field.id != editingFieldID
    }

    /// True when any saved row at rest draws the list-below mark: the legend shows above the saved rows.
    var showsListBelowLegend: Bool {
        saved.contains(where: showsListBelow)
    }

    /// True while a Supplied waits for the row's text.
    func isWaitingForText(fieldID: String) -> Bool {
        markDrafts[fieldID] == .supplied
    }

    /// Drops a Supplied that waits for text (Escape in the row's input).
    func dropValueMarkDraft(fieldID: String) {
        markDrafts[fieldID] = nil
    }

    /// A row menu's choice: `mark` is Unknown, Supplied, or nil for Remove mark. What each does by the
    /// row's state is the table in the plan; a write answers `.wrote` or `.failed`. Nothing happens
    /// while a write is in flight or when the choice is the row's shown mark.
    func requestValueMark(_ mark: CatalogValueMark?, fieldID: String) async -> MetadataBoardValueMarkOutcome {
        guard savingFieldID == nil, let entry = entries.first(where: { $0.field.id == fieldID }),
              mark != shownValueMark(fieldID: fieldID)
        else { return .unchanged }
        switch mark {
        case .unknown:
            if entry.hasValue, entry.mark != .unknown, host.confirmsClear { return .confirm }
            return await markUnknown(fieldID: fieldID) ? .wrote : .failed
        case .supplied:
            if entry.hasValue, entry.mark != .unknown {
                return await write(fieldID: fieldID, valueText: entry.valueText, mark: .supplied) ? .wrote : .failed
            }
            // An empty, inherited or unknown row has no text to mark: the mark waits for the Save.
            markDrafts[fieldID] = .supplied
            if entry.hasValue || entry.inherited != nil { beginEdit(fieldID: fieldID) }
            return .waits
        case nil:
            if markDrafts[fieldID] != nil {
                markDrafts[fieldID] = nil
                return .unchanged
            }
            if entry.mark == .unknown { return await clear(fieldID: fieldID) ? .wrote : .failed }
            return await write(fieldID: fieldID, valueText: entry.valueText, mark: nil) ? .wrote : .failed
        }
    }

    /// Marks a field unknown: writes an empty value with the mark. The row's typed text and waiting
    /// Supplied go, and an edit of it ends. True when written.
    func markUnknown(fieldID: String) async -> Bool {
        await write(fieldID: fieldID, valueText: "", mark: .unknown)
    }

    /// The one guarded write of a row's value and mark: nothing while another write is in flight; a
    /// stored value ends the row's edit; a refusal lands on the row, any other failure where the host
    /// shows failures. True when written.
    private func write(fieldID: String, valueText: String, mark: CatalogValueMark?) async -> Bool {
        guard savingFieldID == nil else { return false }
        savingFieldID = fieldID
        defer { savingFieldID = nil }
        host.clearFailure()
        fieldError = nil
        fieldErrorID = nil
        do {
            let (updated, effects) = try await host.set(fieldID: fieldID, valueText: valueText, mark: mark)
            applySet(updated, fieldID: fieldID, effects: effects)
            if editingFieldID == fieldID { editingFieldID = nil }
            return true
        } catch {
            if case .invalid(let message) = classifySetFailure(error) {
                placeRowError(message, fieldID: fieldID)
            }
            return false
        }
    }

    // MARK: Add row

    /// True when the open add row has a field, a value with text, and no write in flight.
    var canConfirmAddRow: Bool {
        guard let row = addRow, !isSavingAddRow else { return false }
        return !row.fieldID.isEmpty
            && !row.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Opens an empty add row; an open one keeps its field, value and error. A row in edit ends.
    func openAddRow() {
        cancelEdit()
        if addRow == nil { addRow = MetadataBoardAddRow() }
    }

    /// The picker's choice: clears the refusal and the taken notice.
    func pickAddRowField(_ fieldID: String) {
        guard addRow != nil else { return }
        addRow?.fieldID = fieldID
        addRow?.error = nil
        addRow?.takenFieldLabel = nil
    }

    /// The value input's text: clears the refusal.
    func setAddRowValue(_ value: String) {
        guard addRow != nil else { return }
        addRow?.value = value
        addRow?.error = nil
    }

    func closeAddRow() {
        guard !isSavingAddRow else { return }
        addRow = nil
    }

    /// Adds the row's field with its trimmed value. A saved value closes the row; a refusal stays
    /// on it; any other failure shows where the host shows failures and leaves the row as it is.
    func confirmAddRow() async {
        guard canConfirmAddRow, let row = addRow else { return }
        addRow?.error = nil
        isSavingAddRow = true
        defer { isSavingAddRow = false }
        let value = row.value.trimmingCharacters(in: .whitespacesAndNewlines)
        switch await add(fieldID: row.fieldID, valueText: value) {
        case .saved: addRow = nil
        case .invalid(let message): addRow?.error = message
        case .failed: break
        }
    }

    /// Saves a value for a field with no saved value yet (the add row's write).
    func add(fieldID: String, valueText: String) async -> MetadataBoardAddResult {
        host.clearFailure()
        do {
            let (updated, effects) = try await host.set(fieldID: fieldID, valueText: valueText, mark: nil)
            applySet(updated, fieldID: fieldID, effects: effects)
            return .saved
        } catch {
            if case .invalid(let message) = classifySetFailure(error) { return .invalid(message) }
            return .failed
        }
    }

    private enum SetFailure {
        case ownerGone
        case invalid(String)
        case shown
    }

    /// A failed set: `sourcemetadata.invalid` stays on the row; I/O goes
    /// to the host's failure place; nothing shows when the owner is gone.
    private func classifySetFailure(_ error: Error) -> SetFailure {
        guard let message = host.failureMessage(for: error) else { return .ownerGone }
        if isRowRefusal(error) { return .invalid(message) }
        host.showFailure(message)
        return .shown
    }

    /// The message for a `sourcemetadata.invalid` refusal, or nil for any other error.
    private func rowRefusalMessage(_ error: Error) -> String? {
        guard isRowRefusal(error) else { return nil }
        return host.failureMessage(for: error)
    }

    private func isRowRefusal(_ error: Error) -> Bool {
        (error as? CoreInvokeError)?.isMetadataRefusal == true
    }

    private func placeRowError(_ message: String, fieldID: String) {
        fieldError = message
        fieldErrorID = fieldID
    }

    /// Lands an owner's refused write on the row it names: the refused value's field id is
    /// `params[0]`. True when the row took it (its error placed); false when the error is no row
    /// refusal, names no row with a value, or another row holds typed text (that row stays in
    /// edit and the owner shows its general failure); nothing changes then. Typed text is never
    /// discarded: the row's own open edit keeps its buffer; otherwise the refused row opens for
    /// edit, where `PVInlineEdit` draws its error.
    func showRefusal(_ error: Error) -> Bool {
        guard let fieldID = (error as? CoreInvokeError)?.refusedMetadataFieldID,
              savedEntry(fieldID: fieldID) != nil,
              let message = rowRefusalMessage(error)
        else { return false }
        if !typedFieldIDs.subtracting([fieldID]).isEmpty { return false }
        if editingFieldID != fieldID { beginEdit(fieldID: fieldID) }
        placeRowError(message, fieldID: fieldID)
        return true
    }

    /// Dismisses a type's suggestion. True when the host took it.
    @discardableResult
    func dismissSuggestion(fieldID: String) async -> Bool {
        host.clearFailure()
        do {
            let (updated, effects) = try await host.dismissSuggestion(fieldID: fieldID)
            typedFieldIDs.remove(fieldID)
            markDrafts[fieldID] = nil
            host.entries = updated
            host.didWrite(effects)
            syncDrafts()
            return true
        } catch {
            report(error)
            return false
        }
    }

    /// The field ids in the order the board draws them: saved rows, then suggestions. A caller notes
    /// it before a write and hands it to `focusFieldID(after:in:)` after.
    var rowOrder: [String] {
        saved.map(\.field.id) + suggested.map(\.field.id)
    }

    /// The field whose "⋯" takes focus after a write on `fieldID`: its own while it is still on the
    /// board (a choice, or a write that failed), else the row after it in `order`, else the one
    /// before; nil when the board holds no row (focus goes to the Add field control).
    func focusFieldID(after fieldID: String, in order: [String]) -> String? {
        let onBoard = Set(entries.map(\.field.id))
        if onBoard.contains(fieldID) { return fieldID }
        guard let index = order.firstIndex(of: fieldID) else { return nil }
        return order[(index + 1)...].first(where: onBoard.contains)
            ?? order[..<index].last(where: onBoard.contains)
    }

    /// Reorders saved fields only; suggestions stay below in their current order. The move shows at
    /// once, so the next move counts from it, and its write queues behind the ones before it: each
    /// sends the whole order its move produced, one after another, so a reply or a revert never
    /// undoes a later move. Only the newest reply patches the owner's cache; a failure shows what
    /// the store holds (the last reply, else the rows before the first move) and drops the writes
    /// queued behind it.
    func moveSaved(from source: IndexSet, to destination: Int) {
        if reorders.isIdle { reorderBase = host.entries }
        var savedRows = saved
        savedRows.move(fromOffsets: source, toOffset: destination)
        let ordered = savedRows + suggested
        newestOrder = ordered
        host.entries = ordered
        host.clearFailure()
        let fieldIDs = ordered.map(\.field.id)
        reorders.enqueue(
            { [host] in try await host.reorder(fieldIDs: fieldIDs) },
            onReply: { [weak self] reply, isNewest in
                guard let self else { return }
                if isNewest {
                    host.entries = reply.0
                    syncDrafts()
                    host.didWrite(reply.1)
                } else {
                    host.entries = newestOrder
                }
            },
            onFailure: { [weak self] error, lastSuccess in
                guard let self else { return }
                if let lastSuccess {
                    host.entries = lastSuccess.0
                    host.didWrite(lastSuccess.1)
                } else {
                    host.entries = reorderBase
                }
                reorderBase = host.entries
                report(error)
            }
        )
    }

    /// Returns once every queued reorder write has ended. Tests await this after `moveSaved`.
    func settleReorders() async {
        await reorders.settle()
    }

    /// Takes the owner's rows from a `set` answer: the rows, the field's draft, then the effects.
    private func applySet(_ updated: [CatalogMetadataEntry], fieldID: String, effects: CatalogWriteEffects) {
        host.entries = updated
        typedFieldIDs.remove(fieldID)
        markDrafts[fieldID] = nil
        drafts[fieldID] = updated.first { $0.field.id == fieldID }?.valueText ?? ""
        host.didWrite(effects)
    }

    /// Shows a failed write's message; shows nothing when the owner is gone.
    private func report(_ error: Error) {
        if let message = host.failureMessage(for: error) { host.showFailure(message) }
    }
}
