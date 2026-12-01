import SwiftUI

/// Notes stream: existing rows with explicit edit/save/cancel, plus the composer.
struct SourcePageNotesView: View {
    @Bindable var model: SourcePageModel

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVSectionHeader(
                title: L10n.Sources.notesHeading,
                meta: model.notes.items.isEmpty
                    ? nil
                    : L10n.Sources.notesCount(model.notes.items.count)
            )

            if model.notes.items.isEmpty {
                PVEmptyState(
                    icon: .penLine,
                    title: L10n.Sources.notesEmptyTitle,
                    message: L10n.string(L10n.Sources.notesEmptyMessage),
                    compact: true
                )
                .accessibilityIdentifier("sources.page.notes.empty")
            } else {
                let editingID = model.notes.editingNoteID
                ForEach(model.notes.items, id: \.id) { note in
                    SourcePageNoteRow(
                        note: note,
                        notes: model.notes,
                        isEditing: editingID == note.id,
                        onDelete: {
                            model.notes.askDelete(id: note.id)
                        }
                    )
                }
            }

            SourcePageNoteComposer(notes: model.notes, displayName: model.sessionDisplayName)
        }
        .sourcePageSectionTopPadding()
        .pvAnnounce(model.notes.refusedEditAnnouncement)
        .onChange(of: model.notes.refusedEditAnnouncement) { _, new in
            if new != nil { model.notes.refusedEditAnnouncement = nil }
        }
    }
}

/// The new-note box and its Add button. Its own view, so a keystroke re-evaluates the box and not
/// the note list above it.
private struct SourcePageNoteComposer: View {
    @Bindable var notes: SourceNotesSection
    let displayName: String
    private enum Field: Hashable { case editor }
    @FocusState private var focus: Field?

    var body: some View {
        HStack(alignment: .top, spacing: PVSpacing.space6) {
            Text(L10n.Sources.noteComposerAttribution(displayName: displayName))
                .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                .foregroundStyle(PVColor.textFaint)
                .frame(width: SourcePageLayout.notesBylineWidth, alignment: .leading)

            VStack(alignment: .trailing, spacing: PVSpacing.space4) {
                PVTextArea(
                    text: notes.composer.binding(else: ""),
                    lineLimit: 2...8,
                    prompt: L10n.Sources.notePlaceholder,
                    focus: PVFieldFocus($focus, equals: .editor)
                )
                .accessibilityIdentifier("sources.page.noteDraft")
                .pvShowsOnRequest(
                    notes.composer.showRequest,
                    focus: PVFieldFocus($focus, equals: .editor)
                )

                PVButton(
                    L10n.Sources.addNote,
                    variant: .primary,
                    size: .sm,
                    icon: .plus,
                    loading: notes.isSaving
                ) {
                    Task { await notes.add() }
                }
                .disabled((notes.composer.current ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("sources.page.addNote")
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.top, notes.items.isEmpty ? PVSpacing.space7 : 0)
    }
}

private struct SourcePageNoteRow: View {
    let note: CatalogSourceNote
    @Bindable var notes: SourceNotesSection
    let isEditing: Bool
    let onDelete: () -> Void

    private enum Field: Hashable { case editor }
    @FocusState private var focus: Field?

    private var isSaving: Bool { isEditing && notes.edit.isSaving }

    var body: some View {
        HStack(alignment: .top, spacing: PVSpacing.space6) {
            VStack(alignment: .leading, spacing: PVSpacing.space1) {
                Text(note.authorDisplayName)
                    .font(PVFont.body(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textSecondary)
                if !note.createdAt.isEmpty {
                    Text(TimestampFormat.string(note.createdAt, .stamp) ?? note.createdAt)
                        .font(PVFont.mono(size: PVTypeScale.micro))
                        .foregroundStyle(PVColor.textFaint)
                }
            }
            .frame(width: SourcePageLayout.notesBylineWidth, alignment: .leading)

            PVInlineEdit(
                isEditing: isEditing,
                isSaving: isSaving,
                error: isEditing ? notes.edit.error : nil,
                saveLabel: L10n.Sources.saveNote,
                cancelLabel: L10n.Sources.cancelEdit,
                editLabel: L10n.Sources.editNote,
                axis: .vertical,
                accessibilityIdentifierPrefix: "sources.page.note.\(note.id)",
                onEdit: { notes.beginEdit(id: note.id) },
                onSave: { Task { await notes.saveEdit() } },
                onCancel: { notes.cancelEdit() },
                display: {
                    Text(note.body)
                        .font(PVFont.body(size: PVTypeScale.bodySmall, weight: PVFontWeight.regular))
                        .foregroundStyle(PVColor.textSecondary)
                        .padding(.vertical, PVSpacing.space3)
                        .accessibilityIdentifier("sources.page.note.\(note.id)")
                },
                editor: {
                    PVTextArea(
                        text: $notes.editBody,
                        lineLimit: 1...12,
                        activateOnAppear: true,
                        focus: PVFieldFocus($focus, equals: .editor)
                    )
                    .accessibilityIdentifier("sources.page.note.\(note.id)")
                    .pvShowsOnRequest(
                        notes.edit.showRequest,
                        focus: PVFieldFocus($focus, equals: .editor)
                    )
                    .disabled(isSaving)
                },
                restingTrailing: {
                    PVIconButton(.trash, label: L10n.Sources.deleteNote, size: .sm, tone: .danger) {
                        onDelete()
                    }
                    .accessibilityIdentifier("sources.page.note.\(note.id).delete")
                },
                editingTrailing: {
                    PVIconButton(.trash, label: L10n.Sources.deleteNote, size: .sm, tone: .danger) {
                        onDelete()
                    }
                    .disabled(isSaving)
                    .accessibilityIdentifier("sources.page.note.\(note.id).delete")
                }
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, PVSpacing.space6)
        .overlay(alignment: .bottom) {
            PVDivider()
        }
    }
}
