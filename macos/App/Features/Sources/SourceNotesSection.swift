import Foundation
import Observation

/// Snapshot for the note delete confirm (`pvConfirm(item:)`).
struct SourceNoteDeleteItem: Identifiable, Equatable {
    var id: String
}

/// A note's edit in progress: which note, and the body being typed. The draft's value, so the
/// open note is `edit.opened?.id`, which typing never writes.
struct SourceNoteEdit: Equatable {
    var id: String
    var body: String
}

/// Research notes on the Source page: the new-note box and one explicit edit for an existing
/// row (same pattern as description). Both are `PVInlineDraft`s that a reload of the page does
/// not end.
@MainActor
@Observable
final class SourceNotesSection {
    /// The edit of one existing note (one at a time); its saved value is that note's row.
    let edit: PVInlineDraft<SourceNoteEdit>
    /// The new-note box. Its saved value is always empty, so it needs no Begin.
    let composer: PVInlineDraft<String>
    var pendingDelete: SourceNoteDeleteItem?
    /// Counts refused Edits; the notes view speaks the refusal each time it rises.
    private(set) var refusedEditCount = 0

    private let context: SourcePageContext

    init(context: SourcePageContext) {
        self.context = context
        edit = PVInlineDraft(
            saved: { [context] open in
                guard let open, let note = context.workspace?.notes.first(where: { $0.id == open.id }) else {
                    return nil
                }
                return SourceNoteEdit(id: note.id, body: note.body)
            },
            differs: { PVInlineDraft<String>.textDiffers($0.body, $1.body) }
        )
        composer = .text { "" }
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var items: [CatalogSourceNote] { context.workspace?.notes ?? [] }

    /// True while a note edit or the new note is being saved.
    var isSaving: Bool { edit.isSaving || composer.isSaving }

    /// The note whose edit is open; nil when none is, or its note is gone.
    var editingNoteID: String? { edit.isOpen ? edit.opened?.id : nil }

    /// The body the open note edit shows; setting it types into the draft.
    var editBody: String {
        get { edit.current?.body ?? "" }
        set { edit.current?.body = newValue }
    }

    /// The drafts' entries on the window's list of unsaved work, in page order.
    var unsavedEntries: [PVUnsavedAsked] {
        [
            edit.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedNote) }),
            composer.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedNewNote) }),
        ]
    }

    func add() async {
        guard !isSaving else { return }
        await composer.save { value in
            let body = Self.trimmed(value)
            guard !body.isEmpty else { return .kept(error: nil) }
            context.clearPageError()
            do {
                let (note, effects) = try await context.session.saving {
                    try await context.store.addSourceNote(
                        projectDir: context.projectDir,
                        userID: context.userID,
                        sourceID: context.sourceID,
                        body: body
                    )
                }
                context.applyWrite([.note(note)], effects: effects)
                return .saved
            } catch is CatalogSavedWithoutRow {
                return .saved
            } catch {
                context.showFailure(error)
                return .kept(error: nil)
            }
        }
    }

    // MARK: Edit session

    /// Opens `id`'s edit. A note edit with typed changes ends only by its own Save or Cancel:
    /// another Edit shows it instead of opening. An open edit with no changes switches.
    func beginEdit(id: String) {
        guard let note = items.first(where: { $0.id == id }) else { return }
        if edit.isOpen {
            if editingNoteID == id { return }
            if edit.isDirty || edit.isSaving {
                edit.show()
                refusedEditCount += 1
                return
            }
        }
        edit.begin(with: SourceNoteEdit(id: id, body: note.body))
    }

    func cancelEdit() {
        edit.cancel()
    }

    func saveEdit() async {
        guard !isSaving else { return }
        await edit.save { value in
            let trimmed = Self.trimmed(value.body)
            if trimmed.isEmpty {
                return .kept(error: L10n.string(L10n.Sources.noteBodyRequired))
            }
            guard let note = items.first(where: { $0.id == value.id }) else { return .saved }
            if trimmed == note.body { return .saved }
            edit.error = nil
            context.clearPageError()
            do {
                let (updated, effects) = try await context.session.saving {
                    try await context.store.updateSourceNote(
                        projectDir: context.projectDir,
                        userID: context.userID,
                        noteID: value.id,
                        body: trimmed
                    )
                }
                context.applyWrite([.note(updated)], effects: effects)
                return .saved
            } catch is CatalogSavedWithoutRow {
                return .saved
            } catch {
                return .kept(error: context.fail(error))
            }
        }
    }

    func askDelete(id: String) {
        pendingDelete = SourceNoteDeleteItem(id: id)
    }

    func confirmDelete() async {
        guard let id = pendingDelete?.id else { return }
        pendingDelete = nil
        await delete(id: id)
    }

    func delete(id: String) async {
        guard !isSaving else { return }
        context.clearPageError()
        do {
            let effects = try await context.session.saving {
                try await context.store.deleteSourceNote(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    noteID: id
                )
            }
            if edit.opened?.id == id { edit.close() }
            // The effects' `deleted` note id drops the row from the cached page.
            context.session.apply(effects)
        } catch is CatalogSavedWithoutRow {
            if edit.opened?.id == id { edit.close() }
        } catch {
            context.showFailure(error)
        }
    }
}
