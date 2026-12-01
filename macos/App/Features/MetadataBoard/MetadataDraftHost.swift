import Foundation
import Observation

/// A board over rows no write has saved: a form's copy details, sent with its
/// owner's one write as `draft`. Its writes change only its own rows.
@MainActor
@Observable
final class MetadataDraftHost: MetadataBoardHost {
    var entries: [CatalogMetadataEntry]
    @ObservationIgnored let fields: [CatalogMetadataField]
    /// The rows the host opened with, or last saved: what `isChanged` compares against.
    @ObservationIgnored private var opened: [CatalogMetadataEntry]
    /// Suggestions the researcher dismissed, in order; each is sent as a dismissed layout row.
    private var dismissed: [String] = []

    /// Reads the engine's board for the owner with this draft laid over what it stores
    /// (`nil` when nothing changed), so the rows carry the requirements Save would produce.
    typealias Annotate = @MainActor (CatalogMetadataDraft?) async throws -> [CatalogMetadataEntry]

    /// Set by the owner of a sheet once it is built, so the closure can read the sheet's own state (a
    /// created Artifact's id); nil re-reads nothing.
    @ObservationIgnored var annotate: Annotate?
    /// Bumped by every write and by `markSaved`: a re-read that returns after either is dropped.
    @ObservationIgnored private var generation = 0
    /// Bumped by `markSaved` alone: a `set` that returns after it drops its change, as the owner's write stored it.
    @ObservationIgnored private var saves = 0

    /// Where a re-read asked for rows stands (`rereadRows`): `idle` (none asked, or it landed),
    /// `due` (asked, the current reply not in), `failed` (the current read threw; the rows are as
    /// they were).
    enum RowsState: Equatable {
        case idle
        case due
        case failed
    }

    private(set) var rowsState: RowsState = .idle
    /// Run when a re-read's rows replace the host's (`copySettled` while `due`); the board resets its buffers.
    @ObservationIgnored var onRowsReplaced: (() -> Void)?

    @ObservationIgnored var confirmsClear: Bool { false }

    init(entries: [CatalogMetadataEntry], fields: [CatalogMetadataField]) {
        self.entries = entries
        self.fields = fields
        self.opened = entries
    }

    /// The owner's write stored `rows` (the rows that write answered, with the marks the engine
    /// settled): the board shows them, and later changes are measured from here. A
    /// later `draft` carries only changes since, and no longer lists a suggestion dismissed before
    /// the mark; that is safe because `sourcemetadata.apply` writes layout inserts and updates only,
    /// never deletes, so the dismissed layout row the write stored stays.
    func markSaved(_ rows: [CatalogMetadataEntry]) {
        generation += 1
        saves += 1
        entries = rows
        opened = rows
        dismissed = []
        rowsState = .idle
    }

    /// Asks for the engine's rows for the host's draft in place of its own: a type change on a sheet
    /// whose board follows the type. `opened` (what `isChanged` measures from) and the dismissals stay,
    /// so the rows of the new type still count as changed against what the board opened with. Returns
    /// when the read has settled: its rows landed (`idle`), it failed (`failed`), or a newer write made
    /// it stale (`due` until that write's reply).
    func rereadRows() async {
        guard annotate != nil else { return }
        rowsState = .due
        try? await reread(bumpGeneration(), draft)
    }

    // MARK: What the board shows against what it opened with

    /// True when what the board shows differs from what it opened with: a value, the order of the
    /// saved rows, the empty suggestions, or a dismissal. A value typed and put back, or a drag put
    /// back, is unchanged.
    var isChanged: Bool {
        Self.shown(entries) != Self.shown(opened) || !dismissed.isEmpty
    }

    /// What the owner's Save sends, or nil when nothing changed (a never-touched owner keeps no layout).
    /// `values` are the rows with a value, in row order; `layout` lists every row in row order and then
    /// each dismissed suggestion, because `Apply` appends no layout row for a new value.
    var draft: CatalogMetadataDraft? { Self.draft(entries: entries, dismissed: dismissed, opened: opened) }

    /// The draft `entries` and `dismissed` would send, measured against `opened`.
    private static func draft(
        entries: [CatalogMetadataEntry], dismissed: [String], opened: [CatalogMetadataEntry]
    ) -> CatalogMetadataDraft? {
        guard shown(entries) != shown(opened) || !dismissed.isEmpty else { return nil }
        var draft = CatalogMetadataDraft()
        draft.values = entries.filter(\.hasValue).map {
            CatalogMetadataDraft.Value(fieldID: $0.field.id, valueText: $0.valueText, mark: $0.mark)
        }
        draft.layout = entries.enumerated().map { index, row in
            CatalogMetadataDraft.LayoutRow(fieldID: row.field.id, sortOrder: Int32(index), dismissed: false)
        }
        for (k, id) in dismissed.enumerated() {
            draft.layout.append(
                CatalogMetadataDraft.LayoutRow(
                    fieldID: id, sortOrder: Int32(entries.count + k), dismissed: true
                )
            )
        }
        return draft
    }

    private struct Shown: Equatable {
        var saved: [Saved]
        var suggestions: [String]
        struct Saved: Equatable {
            var fieldID: String
            var valueText: String
            var mark: CatalogValueMark?
        }
    }

    /// The board draws saved rows then empty rows (suggestions and unsuggested heads); `moveSaved`
    /// rebuilds the rows that way, so the two groups are compared apart.
    private static func shown(_ rows: [CatalogMetadataEntry]) -> Shown {
        Shown(
            saved: rows.filter(\.hasValue).map { Shown.Saved(fieldID: $0.field.id, valueText: $0.valueText, mark: $0.mark) },
            suggestions: rows.filter { !$0.hasValue }.map(\.field.id)
        )
    }

    // MARK: MetadataBoardHost

    /// The row stays as it was (suggestion and typed text) until the engine has read the change: the
    /// change is built on copies, read, and assigned once. A value the engine refuses never enters.
    func set(fieldID: String, valueText: String, mark: CatalogValueMark?) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        var rows = entries
        var dismissedRows = dismissed
        guard applySet(&rows, &dismissedRows, fieldID: fieldID, valueText: valueText, mark: mark) else { return (entries, .empty) }
        let token = bumpGeneration()
        let epoch = saves
        let owedRows = rowsState == .due
        var reply: [CatalogMetadataEntry]?
        do {
            reply = try await currentReply(token, Self.draft(entries: rows, dismissed: dismissedRows, opened: opened))
        } catch {
            // A refusal of this value rethrows whatever wrote meanwhile, so a refused value never enters.
            if epoch == saves, Self.refusesValue(error, fieldID: fieldID) {
                // The rows a re-read was owed still come, read without the refused value.
                if owedRows, rowsState != .idle {
                    rowsState = .due
                    try? await reread(bumpGeneration(), draft)
                }
                throw error
            }
        }
        guard epoch == saves else { return (entries, .empty) }
        // Entries may have changed during the read (a reorder, a stale write): lay the change over them.
        _ = applySet(&entries, &dismissed, fieldID: fieldID, valueText: valueText, mark: mark)
        if let reply {
            copySettled(reply)
        } else if token != generation || rowsState == .due {
            // Another write ran during the read: the final requirements come from a read of what the board shows.
            try? await reread(bumpGeneration(), draft)
        }
        return (entries, .empty)
    }

    func clear(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        guard let index = entries.firstIndex(where: { $0.field.id == fieldID }) else { return (entries, .empty) }
        if isEmptyRow(entries[index]) {
            entries[index].valueText = ""
            entries[index].hasValue = false
            entries[index].mark = nil
            entries[index].openHref = ""
        } else {
            entries.remove(at: index)
        }
        let token = bumpGeneration()
        try? await reread(token, draft)
        return (entries, .empty)
    }

    func dismissSuggestion(fieldID: String) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        // The engine refuses to dismiss a needed field (`sourcemetadata.DismissSuggestion`).
        guard let index = entries.firstIndex(where: { $0.field.id == fieldID }),
              isEmptyRow(entries[index]), entries[index].isDismissible
        else { return (entries, .empty) }
        entries.remove(at: index)
        dismissed.append(fieldID)
        let token = bumpGeneration()
        try? await reread(token, draft)
        return (entries, .empty)
    }

    /// Puts the value on its row, or appends a row for a field added through Add field. False for an
    /// unknown field.
    private func applySet(
        _ entries: inout [CatalogMetadataEntry], _ dismissed: inout [String],
        fieldID: String, valueText: String, mark: CatalogValueMark?
    ) -> Bool {
        if let index = entries.firstIndex(where: { $0.field.id == fieldID }) {
            let held = opened.first { $0.field.id == fieldID }
            entries[index].valueText = valueText
            entries[index].hasValue = true
            entries[index].mark = mark
            entries[index].openHref = (held?.hasValue == true && held?.valueText == valueText) ? held?.openHref ?? "" : ""
            // The row reads its own text until the engine's re-read brings its printed form.
            entries[index].displayText = ""
        } else if let field = fields.first(where: { $0.id == fieldID }) {
            entries.append(
                CatalogMetadataEntry(
                    field: field, valueText: valueText, hasValue: true, suggested: false,
                    sortOrder: Int32(entries.count), mark: mark
                )
            )
        } else {
            return false
        }
        dismissed.removeAll { $0 == fieldID }
        return true
    }

    private func bumpGeneration() -> Int {
        generation += 1
        return generation
    }

    /// Re-reads the board against `draft` and copies what the engine settles and derives onto the row
    /// of the same field (`copySettled`). Rows, order, values and `inherited` stay the draft's. A reply that returns after a newer write or
    /// a `markSaved` is dropped. Throws the read's failure for a current read.
    private func reread(_ token: Int, _ draft: CatalogMetadataDraft?) async throws {
        if let reply = try await currentReply(token, draft) { copySettled(reply) }
    }

    /// The engine's board for `draft`, or nil when there is nothing to read or a newer write or a
    /// `markSaved` came first.
    private func currentReply(_ token: Int, _ draft: CatalogMetadataDraft?) async throws -> [CatalogMetadataEntry]? {
        guard let annotate else { return nil }
        let reply: [CatalogMetadataEntry]
        do {
            reply = try await annotate(draft)
        } catch {
            if token == generation, rowsState == .due { rowsState = .failed }
            throw error
        }
        return token == generation ? reply : nil
    }

    /// What the engine settles and derives for a draft, copied from its re-read onto the rows the
    /// host holds: the requirement and the list-below flag of every row, and the mark, printed form and link of every row
    /// that has a value in both. The engine settles every mark (`valuemark.Settle`) and prints every
    /// value (`citationformat.Display`); Swift does neither.
    ///
    /// While a re-read asked for rows is `due`, the reply's rows are the board: they replace the host's
    /// (`opened` and the dismissals stay) and `onRowsReplaced` runs.
    private func copySettled(_ reply: [CatalogMetadataEntry]) {
        if rowsState == .due {
            entries = reply
            rowsState = .idle
            onRowsReplaced?()
            return
        }
        let byID = Dictionary(reply.map { ($0.field.id, $0) }, uniquingKeysWith: { first, _ in first })
        for index in entries.indices {
            guard let settled = byID[entries[index].field.id] else { continue }
            entries[index].requirement = settled.requirement
            entries[index].listBelow = settled.listBelow
            guard entries[index].hasValue, settled.hasValue else { continue }
            entries[index].mark = settled.mark
            entries[index].displayText = settled.displayText
            entries[index].openHref = settled.openHref
        }
    }

    /// True for the engine's refusal of the value being set: `sourcemetadata.invalid` naming its field.
    private static func refusesValue(_ error: Error, fieldID: String) -> Bool {
        (error as? CoreInvokeError)?.refusedMetadataFieldID == fieldID
    }

    /// True for a row that stays on the board without a value: a suggestion, or a head a format
    /// reads. The engine says which (`staysWithoutValue`); a row added through Add field has neither.
    private func isEmptyRow(_ row: CatalogMetadataEntry) -> Bool {
        row.suggested || row.staysWithoutValue
    }

    func reorder(fieldIDs: [String]) -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        entries = entries.reordered(by: fieldIDs)
        return (entries, .empty)
    }

    func didWrite(_: CatalogWriteEffects) {}
    func clearFailure() {}
    func failureMessage(for error: Error) -> String? { L10n.Errors.message(for: error) }
    func showFailure(_: String) {}
}

extension GenealogyStore {
    /// The re-read a draft board makes after each change: the engine's draft board for the owner at
    /// `level` with the host's draft laid over it. `owner` is read at each call (an Artifact the first
    /// Save created is an owner from then on); `parents` go only when there is no owner, as the engine
    /// refuses both. `newSource` is read at each call too: a new Source's board (Copy Source), which
    /// goes in place of `owner` and `parents`.
    @MainActor
    func draftBoardAnnotator(
        projectDir: String,
        level: Level,
        owner: @escaping @MainActor () -> MetadataOwner?,
        parents: [MetadataOwner],
        newSource: @escaping @MainActor () -> CatalogNewSource? = { nil }
    ) -> MetadataDraftHost.Annotate {
        { draft in
            let current = owner()
            let newSource = newSource()
            return try await self.getDraftMetadataBoard(
                projectDir: projectDir,
                parents: current == nil && newSource == nil ? parents : [],
                level: level,
                owner: current,
                newSource: newSource,
                metadata: draft
            )
        }
    }
}
