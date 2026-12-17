import SwiftUI

/// Where a board sits, which decides how a researcher adds a field to it.
enum MetadataBoardPlacement {
    /// On the Source page: the section header's Add field button opens the row at the foot.
    case page
    /// In a form: the board draws its own ghost Add field button at the foot.
    case form
}

/// One owner's metadata board: saved reorderable rows, type suggestions, the
/// empty state and the inline Add field row. The page draws the section header
/// around it, and owns the confirm (`MetadataBoardDialogs`) the board asks for.
struct MetadataBoardView: View {
    @Bindable var board: MetadataBoardModel
    let placement: MetadataBoardPlacement
    /// Prefix of every accessibility identifier the board draws (`<prefix>.list`, `<prefix>.<fieldID>.value`, …).
    let accessibilityIdentifierPrefix: String
    /// Asks the page to confirm a removal the board needs confirmed (`confirmsClear`): the board has
    /// written nothing. A host that never confirms (a draft) passes a closure that does not run.
    let onConfirm: (MetadataBoardConfirmItem.Action, _ fieldID: String) -> Void
    /// The page's Add field button, outside the board in the section header: where focus goes
    /// when no row is left. A form board draws its own and leaves this nil.
    var addFieldFocus: PVFieldFocus? = nil
    /// False while the board is under another view that keeps it mounted (a closed panel): it gives up
    /// the keyboard and takes it back, to the same control, when it is true again. Its typing stays.
    var isActive = true

    @Environment(\.pvWidthClass) private var widthClass
    @FocusState private var focus: MetadataBoardFocus?
    /// The control that had focus when the board went inactive.
    @State private var restoredFocus: MetadataBoardFocus?
    /// What VoiceOver is told a write came to; set after the write, so the same words speak again.
    @State private var announcement: String?

    /// A row menu's choice. A write or a failure leaves focus on that field's control again, also
    /// after the row moved between the suggestions and the saved list, and the next row's when it
    /// left the board; a Supplied that waits puts it in the row's input.
    private func choose(_ mark: CatalogValueMark?, fieldID: String) {
        let order = board.rowOrder
        Task {
            switch await board.requestValueMark(mark, fieldID: fieldID) {
            case .confirm:
                onConfirm(.markUnknown, fieldID)
            case .wrote:
                moveFocus(afterWriteOn: fieldID, in: order)
                announceValue(of: fieldID)
            case .unchanged, .failed:
                moveFocus(afterWriteOn: fieldID, in: order)
            case .waits:
                // An inherited or unknown row's edit opens with its text area active.
                if board.editingFieldID != fieldID { moveFocus(.value(fieldID)) }
            }
        }
    }

    /// Dismisses a suggestion, then focuses the control the model names (its own after a failure).
    private func dismiss(fieldID: String) {
        let order = board.rowOrder
        Task {
            await board.dismissSuggestion(fieldID: fieldID)
            moveFocus(afterWriteOn: fieldID, in: order)
        }
    }

    /// Focus lands after the row's rebuilt views exist.
    private func moveFocus(_ target: MetadataBoardFocus?) {
        DispatchQueue.main.async { focus = target }
    }

    /// Focus goes where the model says after a write on `fieldID`; the Add field button when no row
    /// is left: the form's own, or the page's through `addFieldFocus`.
    private func moveFocus(afterWriteOn fieldID: String, in order: [String]) {
        if let next = board.focusFieldID(after: fieldID, in: order) {
            moveFocus(.valueMark(next))
        } else if placement == .form {
            moveFocus(.addField)
        } else if let addFieldFocus {
            DispatchQueue.main.async { addFieldFocus.focus() }
        } else {
            moveFocus(nil)
        }
    }

    /// Tells VoiceOver the row's value after a mark was written: as the row speaks it, the plain
    /// value after Remove mark.
    private func announceValue(of fieldID: String) {
        guard let entry = board.entries.first(where: { $0.field.id == fieldID }) else { return }
        announcement = nil
        let spoken = MetadataDisplayText.spoken(field: entry.field.label, entry: entry) ?? entry.valueText
        DispatchQueue.main.async { announcement = spoken }
    }

    private func rowMenu(_ entry: CatalogMetadataEntry) -> MetadataBoardRowMenu {
        let fieldID = entry.field.id
        return MetadataBoardRowMenu(
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            entry: entry,
            shown: board.shownValueMark(fieldID: fieldID),
            focus: PVFieldFocus($focus, equals: .valueMark(fieldID)),
            onChoose: { choose($0, fieldID: fieldID) },
            onDismiss: { dismiss(fieldID: fieldID) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if placement == .page, board.saved.isEmpty, board.suggested.isEmpty {
                PVEmptyState(
                    icon: .list,
                    title: L10n.Sources.metadataEmptyTitle,
                    message: L10n.string(L10n.Sources.metadataEmptyMessage),
                    compact: true
                )
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).empty")
            } else {
                if !board.saved.isEmpty {
                    VStack(alignment: .leading, spacing: PVSpacing.space3) {
                        if board.showsListBelowLegend {
                            MetadataBoardCaption(L10n.string(L10n.Sources.metadataListBelow), isWarning: true)
                                .padding(.horizontal, PVSpacing.space4)
                                .accessibilityHidden(true)
                                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).listBelowLegend")
                        }
                        PVReorderableList(
                            items: board.saved,
                            freezesHeight: board.editingFieldID != nil,
                            onMove: { source, destination in
                                Task { await board.moveSaved(from: source, to: destination) }
                            }
                        ) { entry in
                            savedRow(entry)
                        }
                        .accessibilityIdentifier("\(accessibilityIdentifierPrefix).list")
                    }
                }

                if !board.suggested.isEmpty {
                    VStack(alignment: .leading, spacing: PVSpacing.space4) {
                        Text(L10n.Sources.metadataSuggestionsHeading)
                            .pvMicroCaps()
                            .foregroundStyle(PVColor.textFaint)
                            .padding(.top, board.saved.isEmpty ? 0 : PVSpacing.space7)

                        if board.suggested.contains(where: { $0.boardMarkKind != nil }) {
                            MetadataBoardLegend(accessibilityIdentifier: "\(accessibilityIdentifierPrefix).legend")
                        }

                        ForEach(board.suggested) { entry in
                            let fieldID = entry.field.id
                            let error = board.fieldErrorID == fieldID ? board.fieldError : nil
                            let onSave: (String) -> Void = { value in
                                board.drafts[fieldID] = value
                                Task { await board.save(fieldID: fieldID) }
                            }
                            if let inherited = entry.inherited {
                                MetadataBoardInheritedRow(
                                    accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                                    entry: entry,
                                    inherited: inherited,
                                    isEditing: board.editingFieldID == fieldID,
                                    isSaving: board.savingFieldID == fieldID,
                                    error: error,
                                    onTyped: { board.setTyped($0, fieldID: fieldID) },
                                    onBeginEdit: { board.beginEdit(fieldID: fieldID) },
                                    onCancel: { board.cancelEdit() },
                                    onSave: onSave,
                                    caption: waitingCaption(fieldID),
                                    menu: rowMenu(entry)
                                )
                            } else {
                                MetadataBoardSuggestionRow(
                                    accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                                    entry: entry,
                                    isSaving: board.savingFieldID == fieldID,
                                    error: error,
                                    onTyped: { board.setTyped($0, fieldID: fieldID) },
                                    onSave: onSave,
                                    caption: waitingCaption(fieldID),
                                    valueFocus: PVFieldFocus($focus, equals: .value(fieldID)),
                                    onEscape: { board.dropValueMarkDraft(fieldID: fieldID) },
                                    menu: rowMenu(entry)
                                )
                            }
                        }
                    }
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).suggestions")
                }
            }

            if board.addRow != nil {
                MetadataBoardAddRowView(
                    board: board,
                    comboWidth: placement == .form ? 168 : 150,
                    accessibilityIdentifierPrefix: accessibilityIdentifierPrefix
                )
            } else if placement == .form {
                HStack {
                    PVButton(
                        L10n.Sources.addMetadata, variant: .ghost, size: .sm, icon: .plus,
                        focus: PVFieldFocus($focus, equals: .addField)
                    ) {
                        board.openAddRow()
                    }
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).add")
                    Spacer(minLength: 0)
                }
            }
        }
        .pvAnnounce(announcement)
        .onChange(of: isActive) { _, active in
            if active {
                // Only a swap hands the cursor back, not widening to Wide.
                if widthClass != .wide { focus = restoredFocus }
                restoredFocus = nil
            } else {
                restoredFocus = focus
                focus = nil
            }
        }
    }

    /// "Supplied when saved", under a row's edit while its Supplied waits for the text.
    private func waitingCaption(_ fieldID: String) -> String? {
        board.isWaitingForText(fieldID: fieldID) ? L10n.string(L10n.Sources.metadataSuppliedWaiting) : nil
    }

    private func savedRow(_ entry: CatalogMetadataEntry) -> some View {
        HStack(alignment: .top, spacing: PVSpacing.space5) {
            PVReorderHandle()
                .padding(.top, 6)
            MetadataBoardLabel(
                text: entry.field.label,
                topPadding: 6,
                emphasized: true,
                listBelow: board.showsListBelow(entry)
            )
            // A marked value speaks its field's name with its mark.
            .accessibilityHidden(entry.mark != nil)

            MetadataBoardTextEditor(
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                entry: entry,
                editLabel: L10n.Sources.editMetadataValueLabel(field: entry.field.label),
                startText: entry.valueText,
                caption: waitingCaption(entry.field.id),
                isEditing: board.editingFieldID == entry.field.id,
                isSaving: board.savingFieldID == entry.field.id,
                error: board.fieldErrorID == entry.field.id
                    ? board.fieldError
                    : nil,
                onTyped: { board.setTyped($0, fieldID: entry.field.id) },
                onBeginEdit: { board.beginEdit(fieldID: entry.field.id) },
                onSave: { value in
                    board.drafts[entry.field.id] = value
                    Task { await board.save(fieldID: entry.field.id) }
                },
                onCancel: { board.cancelEdit() },
                display: {
                    VStack(alignment: .leading, spacing: PVSpacing.space1) {
                        MetadataValueText(
                            entry: entry,
                            accessibilityIdentifier: "\(accessibilityIdentifierPrefix).\(entry.field.id).value",
                            lineLimit: nil,
                            chrome: true
                        )
                        // A marked row speaks the sentence after its value; the icon and the legend are not read.
                        .accessibilityHint(board.showsListBelow(entry) ? L10n.string(L10n.Sources.metadataListBelow) : "")
                        MetadataBoardOverridesCaption(
                            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix, entry: entry
                        )
                    }
                },
                restingTrailing: {
                    PVIconButton(
                        .trash,
                        label: L10n.Sources.deleteMetadataValueLabel(field: entry.field.label),
                        size: .sm,
                        tone: .danger,
                        action: {
                            Task {
                                if await board.requestClear(fieldID: entry.field.id) { onConfirm(.clear, entry.field.id) }
                            }
                        }
                    )
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(entry.field.id).delete")
                    rowMenu(entry)
                }
            )
        }
        .padding(.vertical, PVSpacing.space3)
        .padding(.horizontal, PVSpacing.space4)
    }
}

/// The inline Add field row at the foot of a board: a field picker, a value
/// input, ✓ and ✕, and under them the refusal or the "taken" notice. ✓ saves at
/// once; Escape closes the row. While drawn it is the sheet's one inner edit.
private struct MetadataBoardAddRowView: View {
    @Bindable var board: MetadataBoardModel
    let comboWidth: CGFloat
    let accessibilityIdentifierPrefix: String

    private enum Field { case picker }
    @FocusState private var focus: Field?

    var body: some View {
        let prefix = "\(accessibilityIdentifierPrefix).addRow"
        VStack(alignment: .leading, spacing: PVSpacing.space2) {
            PVCard(cornerRadius: PVRadius.sm) {
                HStack(spacing: PVSpacing.space4) {
                    PVComboBox(
                        selection: Binding(
                            get: { board.addRow?.fieldID ?? "" },
                            set: { board.pickAddRowField($0) }
                        ),
                        options: board.fieldComboOptions,
                        size: .sm,
                        placeholder: L10n.Sources.metadataField,
                        emptyLabel: L10n.Sources.typeNoMatch,
                        isInvalid: false,
                        label: L10n.Sources.metadataField,
                        accessibilityIdentifierPrefix: "\(prefix).field",
                        focus: PVFieldFocus($focus, equals: .picker)
                    )
                    .onAppear { DispatchQueue.main.async { focus = .picker } }
                    .frame(width: comboWidth)
                    PVInput(
                        text: Binding(
                            get: { board.addRow?.value ?? "" },
                            set: { board.setAddRowValue($0) }
                        ),
                        size: .sm,
                        mono: true,
                        prompt: L10n.Sources.metadataValue,
                        isInvalid: board.addRow?.error != nil
                    )
                    .onSubmit { Task { await board.confirmAddRow() } }
                    .accessibilityLabel(L10n.string(L10n.Sources.metadataValue))
                    .accessibilityIdentifier("\(prefix).value")
                    PVInlineEditActions(
                        isSaving: board.isSavingAddRow,
                        saveLabel: L10n.Sources.metadataAddRowConfirmLabel,
                        cancelLabel: L10n.Sources.metadataAddRowCancelLabel,
                        saveDisabled: !board.canConfirmAddRow,
                        style: .iconRow,
                        accessibilityIdentifierPrefix: prefix,
                        onSave: { Task { await board.confirmAddRow() } },
                        onCancel: { board.closeAddRow() }
                    )
                }
                .padding(.vertical, PVSpacing.space4)
                .padding(.horizontal, PVSpacing.space5)
            }
            if let error = board.addRow?.error, !error.isEmpty {
                PVErrorText(error, size: .caption)
            } else if let taken = board.addRow?.takenFieldLabel {
                MetadataBoardCaption(L10n.Sources.metadataAddRowFieldTaken(field: taken))
                    .pvAnnounce(L10n.Sources.metadataAddRowFieldTaken(field: taken))
            }
        }
        // The ✕ takes Escape; the enclosing sheet's own Escape stands down while the row is open.
        .pvSheetInnerEdit(true)
    }
}

/// The dashed card a suggested row sits in: a type's suggested field with nothing typed (the
/// quick-add row) or one whose value the owner inherits.
private struct MetadataBoardSuggestionCard<Content: View>: View {
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        PVCard(border: .dashed, cornerRadius: PVRadius.sm) {
            content()
                .padding(.vertical, PVSpacing.space4)
                .padding(.horizontal, MetadataBoardSuggestionCardMetrics.horizontalPadding)
        }
    }
}

/// The suggestion card's side inset, which the label's dot reads to sit midway between the dashed
/// edge and the name (a generic card's static is not reachable without its argument).
private enum MetadataBoardSuggestionCardMetrics {
    static let horizontalPadding: CGFloat = PVSpacing.space5
}

/// A row's "⋯" menu, the last control on the row at rest: Mark unknown, Mark supplied and Remove
/// mark (`PVValueMarkMenu`), then Dismiss suggestion on an empty row a type suggests. Icon-only,
/// on the button's trailing edge.
struct MetadataBoardRowMenu: View {
    let accessibilityIdentifierPrefix: String
    let entry: CatalogMetadataEntry
    /// The mark the row shows: its waiting Supplied, else its own value's mark.
    let shown: CatalogValueMark?
    let focus: PVFieldFocus
    let onChoose: (CatalogValueMark?) -> Void
    let onDismiss: () -> Void

    /// The menu's items: the mark items, then Dismiss suggestion when the row is dismissible.
    static func items(
        accessibilityIdentifierPrefix: String,
        entry: CatalogMetadataEntry,
        shown: CatalogValueMark?,
        onChoose: @escaping (CatalogValueMark?) -> Void,
        onDismiss: @escaping () -> Void
    ) -> [PVActionMenuItem] {
        let prefix = "\(accessibilityIdentifierPrefix).\(entry.field.id)"
        var items = PVValueMarkMenu.items(shown: shown, identifierPrefix: prefix, onChoose: onChoose)
        if entry.isDismissible {
            items.append(PVActionMenuItem(
                title: L10n.Sources.dismissMetadataSuggestion, accessibilityIdentifier: "\(prefix).dismiss", action: onDismiss
            ))
        }
        return items
    }

    var body: some View {
        PVMenuButton(
            L10n.Sources.metadataRowMenuLabel(field: entry.field.label),
            variant: .ghost, size: .sm, icon: .ellipsis, iconOnly: true, focus: focus, menuEdge: .trailing,
            accessibilityIdentifier: "\(accessibilityIdentifierPrefix).\(entry.field.id).valueMark",
            items: Self.items(
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix, entry: entry, shown: shown,
                onChoose: onChoose, onDismiss: onDismiss
            )
        )
    }
}

/// Suggestion quick-add row with a local draft, for a field the owner inherits nothing for.
private struct MetadataBoardSuggestionRow: View {
    let accessibilityIdentifierPrefix: String
    let entry: CatalogMetadataEntry
    let isSaving: Bool
    var error: String? = nil
    let onTyped: (Bool) -> Void
    let onSave: (String) -> Void
    /// "Supplied when saved" while a Supplied waits for this row's text, else nil.
    let caption: String?
    let valueFocus: PVFieldFocus
    /// Escape drops a waiting Supplied beside the typed text.
    let onEscape: () -> Void
    let menu: MetadataBoardRowMenu

    @State private var draft = ""

    var body: some View {
        let fieldID = entry.field.id
        return MetadataBoardSuggestionCard {
            VStack(alignment: .leading, spacing: PVSpacing.space2) {
                HStack(alignment: .top, spacing: PVSpacing.space5) {
                    MetadataBoardLabel(
                        text: entry.field.label,
                        leadingInset: PVReorderHandle.width,
                        topPadding: 6,
                        markKind: entry.boardMarkKind
                    )
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: PVSpacing.space1) {
                        PVInput(
                            text: $draft,
                            size: .sm,
                            mono: true,
                            prompt: L10n.Sources.metadataSuggestionPlaceholder,
                            isInvalid: error != nil,
                            focus: valueFocus
                        )
                        .onSubmit { onSave(draft) }
                        .accessibilityLabel(
                            L10n.Sources.metadataRequirementName(field: entry.field.label, kind: entry.boardMarkKind)
                        )
                        .accessibilityHint([entry.boardChainHint, caption].compactMap { $0 }.joined(separator: " "))
                        .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(fieldID).value")
                        if let caption {
                            MetadataBoardCaption(caption)
                                .padding(.horizontal, PVInputChrome.horizontalInset)
                                .accessibilityHidden(true)
                        }
                    }

                    PVButton(
                        L10n.Sources.saveMetadataSuggestion,
                        variant: .ghost,
                        size: .sm,
                        loading: isSaving
                    ) {
                        onSave(draft)
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(fieldID).save")

                    menu
                }
                if let error, !error.isEmpty {
                    PVErrorText(error, size: .caption)
                }
            }
        }
        // Typed text or a waiting Supplied in the focused input is an inner edit: Escape drops it
        // before the sheet reacts.
        .pvSheetInnerEdit(valueFocus.isActive() && (!draft.isEmpty || caption != nil))
        .onExitCommand {
            draft = ""
            onEscape()
        }
        .onChange(of: draft) { _, text in onTyped(!text.isEmpty) }
    }
}

/// A suggested row whose owner inherits a value: the value read only, with the level it comes
/// from, and the board's inline edit opening empty to override it. The edit is the saved rows'
/// own, so it holds the sheet's Escape itself.
private struct MetadataBoardInheritedRow: View {
    let accessibilityIdentifierPrefix: String
    let entry: CatalogMetadataEntry
    let inherited: CatalogInheritedMetadataValue
    let isEditing: Bool
    let isSaving: Bool
    var error: String? = nil
    let onTyped: (Bool) -> Void
    let onBeginEdit: () -> Void
    let onCancel: () -> Void
    let onSave: (String) -> Void
    /// "Supplied when saved" while a Supplied waits for the row's override text, else nil.
    let caption: String?
    let menu: MetadataBoardRowMenu

    var body: some View {
        let fieldID = entry.field.id
        let level = L10n.CitationFormats.levelName(inherited.level)
        let shown = inherited.shownText
        return MetadataBoardSuggestionCard {
            HStack(alignment: .top, spacing: PVSpacing.space5) {
                // The spoken label of the value carries the field's name.
                MetadataBoardLabel(
                    text: entry.field.label,
                    leadingInset: PVReorderHandle.width,
                    topPadding: 6,
                    markKind: entry.boardMarkKind
                )
                .accessibilityHidden(true)
                MetadataBoardTextEditor(
                    accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                    entry: entry,
                    editLabel: L10n.Sources.overrideMetadataValueLabel(field: entry.field.label),
                    editHint: L10n.Sources.metadataInheritedHint,
                    startText: "",
                    caption: caption,
                    isEditing: isEditing,
                    isSaving: isSaving,
                    error: error,
                    onTyped: onTyped,
                    onBeginEdit: onBeginEdit,
                    onSave: onSave,
                    onCancel: onCancel,
                    display: {
                        VStack(alignment: .leading, spacing: PVSpacing.space1) {
                            MetadataValueText(
                                text: shown,
                                openURL: inherited.openURL,
                                accessibilityIdentifier: "\(accessibilityIdentifierPrefix).\(fieldID).inherited",
                                lineLimit: 1,
                                chrome: true,
                                secondary: true,
                                italic: inherited.mark == .unknown
                            )
                            // A link is its own element and speaks the same label.
                            .accessibilityLabel(
                                L10n.Sources.metadataInheritedAccessibility(
                                    field: L10n.Sources.metadataRequirementName(
                                        field: entry.field.label, kind: entry.boardMarkKind
                                    ),
                                    level: level, value: shown
                                )
                            )
                            // Both the label and the editor's caption say where the value comes from.
                            MetadataBoardCaption(L10n.Sources.metadataInheritedFrom(level: level))
                                .padding(.horizontal, PVInputChrome.horizontalInset)
                                .accessibilityHidden(true)
                                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(fieldID).inheritedFrom")
                        }
                    },
                    restingTrailing: { menu }
                )
            }
        }
    }
}

private extension CatalogInheritedMetadataValue {
    /// The text a row draws: the engine's printed value, or "Unknown" for an unknown value that
    /// prints nothing.
    var shownText: String {
        MetadataDisplayText.shown(displayText: displayText, valueText: "", mark: mark)
    }
}

/// What a value overrides, under it at rest and in edit: nothing when the owner inherits nothing
/// for the field. At most two lines, the whole text on hover.
private struct MetadataBoardOverridesCaption: View {
    let accessibilityIdentifierPrefix: String
    let entry: CatalogMetadataEntry

    var body: some View {
        if let inherited = entry.inherited {
            MetadataBoardCaption(
                L10n.Sources.metadataOverrides(
                    level: L10n.CitationFormats.levelName(inherited.level), value: inherited.shownText
                ),
                lineLimit: 2
            )
            .padding(.horizontal, PVInputChrome.horizontalInset)
            .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(entry.field.id).overrides")
        }
    }
}

/// The board's one inline editor for a text value, saved or inherited, with a **local** draft so
/// keystrokes do not rewrite `MetadataBoardModel.drafts` (and rebuild the reorderable `List`) on
/// every character — that was dropping TextField focus and feeling multi-second laggy. The caller
/// supplies the resting display and trailing control, the edit label and the text an edit opens
/// with. Return is a newline; Save saves.
private struct MetadataBoardTextEditor<Display: View, RestingTrailing: View>: View {
    let accessibilityIdentifierPrefix: String
    let entry: CatalogMetadataEntry
    let editLabel: String
    var editHint: LocalizedStringResource? = nil
    /// What an edit opens with and Cancel restores: the saved value, or nothing for an inherited one.
    let startText: String
    /// Under the text area in edit, above the overrides caption ("Supplied when saved").
    var caption: String? = nil
    let isEditing: Bool
    let isSaving: Bool
    var error: String? = nil
    let onTyped: (Bool) -> Void
    let onBeginEdit: () -> Void
    let onSave: (String) -> Void
    let onCancel: () -> Void
    @ViewBuilder let display: () -> Display
    @ViewBuilder let restingTrailing: () -> RestingTrailing

    @State private var draft = ""

    private func beginEdit() {
        draft = startText
        onBeginEdit()
    }

    var body: some View {
        let fieldID = entry.field.id
        return PVInlineEdit(
            isEditing: isEditing,
            isSaving: isSaving,
            error: error,
            saveLabel: L10n.Sources.saveMetadataValue,
            cancelLabel: L10n.Sources.cancelEdit,
            editLabel: editLabel,
            editHint: editHint,
            saveDisabled: draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            axis: .horizontal,
            actionsStyle: .iconStack,
            accessibilityIdentifierPrefix: "\(accessibilityIdentifierPrefix).\(fieldID)",
            onEdit: beginEdit,
            onSave: { onSave(draft) },
            onCancel: {
                draft = startText
                onCancel()
            },
            display: display,
            editor: {
                VStack(alignment: .leading, spacing: PVSpacing.space1) {
                    PVTextArea(
                        text: $draft,
                        lineLimit: 1...6,
                        typography: .mono,
                        isInvalid: error != nil,
                        activateOnAppear: true
                    )
                    .disabled(isSaving)
                    .accessibilityLabel(entry.field.label)
                    .accessibilityHint(caption ?? "")
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).\(fieldID).value")
                    if let caption {
                        MetadataBoardCaption(caption)
                            .padding(.horizontal, PVInputChrome.horizontalInset)
                            .accessibilityHidden(true)
                    }
                    MetadataBoardOverridesCaption(
                        accessibilityIdentifierPrefix: accessibilityIdentifierPrefix, entry: entry
                    )
                }
            },
            restingTrailing: restingTrailing,
            editingTrailing: { EmptyView() }
        )
        .onChange(of: isEditing, initial: true) { _, editing in
            if editing {
                draft = startText
            } else {
                onTyped(false)
            }
        }
        .onChange(of: draft) { _, text in onTyped(isEditing && text != startText) }
    }
}

/// One metadata value, drawn the same on a board row and in a card's read-only
/// copy details: mono caption, and a value with a safe link (`openURL`, set
/// only for a url value) as a plain underlined link button. `chrome` adds the board row's resting inset so
/// entering edit does not shift glyphs; `lineLimit` nil wraps, 1 truncates the tail.
struct MetadataValueText: View {
    let text: String
    let openURL: URL?
    let accessibilityIdentifier: String
    var lineLimit: Int?
    var chrome: Bool
    /// Quieter colour, for a value the row only inherits.
    var secondary = false
    var italic = false
    /// What VoiceOver reads for a marked own value (`MetadataDisplayText.spoken`); nil leaves the text as it is.
    private(set) var spokenLabel: String?

    @Environment(\.openURL) private var openURLAction

    init(
        text: String, openURL: URL?, accessibilityIdentifier: String, lineLimit: Int?,
        chrome: Bool, secondary: Bool = false, italic: Bool = false
    ) {
        self.text = text
        self.openURL = openURL
        self.accessibilityIdentifier = accessibilityIdentifier
        self.lineLimit = lineLimit
        self.chrome = chrome
        self.secondary = secondary
        self.italic = italic
    }

    /// A value as the citation prints it (`MetadataDisplayText`): a marked own value reads its
    /// printed form and speaks as "<field>, unknown: n.p."; an unknown one with no text of its own
    /// draws in italic secondary ink.
    init(entry: CatalogMetadataEntry, accessibilityIdentifier: String, lineLimit: Int?, chrome: Bool) {
        let shown = MetadataDisplayText.shown(displayText: entry.displayText, valueText: entry.valueText, mark: entry.mark)
        let unknownWithoutText = entry.mark == .unknown && entry.valueText.isEmpty
        self.init(
            text: shown, openURL: entry.openURL,
            accessibilityIdentifier: accessibilityIdentifier, lineLimit: lineLimit, chrome: chrome,
            secondary: unknownWithoutText, italic: unknownWithoutText
        )
        spokenLabel = MetadataDisplayText.spoken(field: entry.field.label, entry: entry)
    }

    var body: some View {
        labelled(content)
    }

    @ViewBuilder
    private func labelled(_ content: some View) -> some View {
        if let spokenLabel { content.accessibilityLabel(spokenLabel) } else { content }
    }

    @ViewBuilder
    private var content: some View {
        if let url = openURL {
            Button {
                openURLAction(url)
            } label: {
                valueText
                    .foregroundStyle(PVColor.textLink)
                    .underline(true, color: PVColor.textLink)
            }
            .buttonStyle(.plain)
            .modifier(MetadataValueChromeIf(chrome: chrome))
            .accessibilityIdentifier(accessibilityIdentifier)
            .help(lineLimit == nil
                ? L10n.string(L10n.Sources.openMetadataURL)
                : "\(L10n.string(L10n.Sources.openMetadataURL))\n\(text)")
        } else {
            valueText
                .foregroundStyle(secondary ? PVColor.textSecondary : PVColor.textPrimary)
                .modifier(MetadataValueChromeIf(chrome: chrome))
                .accessibilityIdentifier(accessibilityIdentifier)
                // A truncated value shows whole on hover.
                .help(lineLimit == nil ? "" : text)
        }
    }

    private var valueText: some View {
        Text(verbatim: text)
            .font(PVFont.mono(size: PVTypeScale.caption))
            .italic(italic)
            .lineLimit(lineLimit)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: lineLimit == nil)
    }
}

private struct MetadataValueChromeIf: ViewModifier {
    let chrome: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if chrome { content.metadataBoardValueChrome() } else { content }
    }
}

/// Resting metadata value chrome that matches `PVTextArea` `.mono` insets so
/// entering inline edit does not shift the glyphs when the border appears.
private struct MetadataBoardValueChrome: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, PVInputChrome.horizontalInset)
            .padding(.vertical, PVTextArea.Typography.mono.verticalPadding)
            .overlay(
                RoundedRectangle(cornerRadius: PVRadius.sm, style: .continuous)
                    .stroke(Color.clear, lineWidth: 1)
            )
    }
}

private extension View {
    func metadataBoardValueChrome() -> some View {
        modifier(MetadataBoardValueChrome())
    }
}

/// Label column used by metadata saved / suggestion rows.
private struct MetadataBoardLabel: View {
    static let width: CGFloat = 132
    /// The status dot's square.
    private static let dotSquare: CGFloat = 20
    let text: String
    /// Leading inset so suggestion labels align with saved-row labels.
    var leadingInset: CGFloat = 0
    var topPadding: CGFloat = 0
    /// Saved rows use a stronger field name; suggestions stay a muted caption.
    var emphasized: Bool = false
    /// The status dot drawn in the leading inset; nil draws the inset empty.
    var markKind: MetadataBoardMarkKind?
    /// The warning icon after the name: the source list never prints this row's value
    /// (`CatalogMetadataEntry.listBelow`). The icon wraps with the name's last word and is not read.
    var listBelow: Bool = false

    private var nameFont: (size: CGFloat, weight: CGFloat) {
        emphasized ? (PVTypeScale.bodySmall, PVFontWeight.semibold) : (PVTypeScale.caption, PVFontWeight.regular)
    }

    var body: some View {
        let font = nameFont
        // The dot sits in the leading inset on the name's first line: its centre at the name's
        // x-height middle, the place a bullet sits, so a wrapped name keeps it on line one. It is
        // shifted left so its centre is as far from the card's dashed edge as from the name.
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if leadingInset > 0 {
                dot(xHeight: PVFont.nsBody(size: font.size, weight: font.weight).xHeight)
            }
            nameText
                .font(PVFont.body(size: font.size, weight: font.weight))
                .foregroundStyle(emphasized ? PVColor.textPrimary : PVColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: Self.width, alignment: .leading)
                .accessibilityLabel(Text(verbatim: text))
        }
        .padding(.top, topPadding)
    }

    /// The name, then the warning icon when `listBelow`, as one run of text so the icon wraps with the last word.
    private var nameText: Text {
        guard listBelow else { return Text(verbatim: text) }
        let icon = Text(Image(systemName: PVSymbol.warning.rawValue))
            .font(PVFont.body(size: PVTypeScale.caption))
            .foregroundStyle(PVColor.warning)
        return Text(verbatim: text) + Text(verbatim: " ") + icon
    }

    @ViewBuilder
    private func dot(xHeight: CGFloat) -> some View {
        Group {
            if let markKind {
                // A plain mark: no hover, click or focus. The legend under "Suggested by this
                // type" says what it means, and the input's spoken name says it to VoiceOver.
                PVStatusDot(style: markKind.dotStyle)
                    .frame(width: Self.dotSquare, height: Self.dotSquare)
                    .accessibilityHidden(true)
                    .padding(.leading, -MetadataBoardSuggestionCardMetrics.horizontalPadding / 2)
            } else {
                Color.clear
            }
        }
        .frame(width: leadingInset, alignment: .leading)
        .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + xHeight / 2 }
    }
}

/// The key to the board's status marks, drawn under "Suggested by this type": the four dots and
/// their names, always all four. VoiceOver reads it as one element; its items are hidden.
private struct MetadataBoardLegend: View {
    let accessibilityIdentifier: String

    /// The legend dot's square.
    private static let legendDotSquare: CGFloat = 12

    var body: some View {
        PVFlowLayout(spacing: PVSpacing.space7, lineSpacing: PVSpacing.space3) {
            ForEach(MetadataBoardMarkKind.allCases, id: \.self) { kind in
                HStack(spacing: PVSpacing.space3) {
                    PVStatusDot(style: kind.dotStyle)
                        .frame(width: Self.legendDotSquare, height: Self.legendDotSquare)
                    Text(L10n.Sources.metadataMarkName(kind))
                        .font(PVFont.body(size: PVTypeScale.caption, weight: PVFontWeight.regular))
                        .foregroundStyle(PVColor.textMuted)
                        .fixedSize()
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            L10n.Sources.metadataMarksLegend(
                MetadataBoardMarkKind.allCases.map { L10n.string(L10n.Sources.metadataMarkName($0)) }.joined(separator: ", ")
            )
        )
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

/// The muted sentence under a board row's value or editor: where an inherited value comes from,
/// what a value overrides, the add row's taken notice. Text, not a Badge: it is a sentence, not
/// a status. A `lineLimit` truncates its tail and shows the whole text on hover.
private struct MetadataBoardCaption: View {
    let text: String
    let lineLimit: Int?
    /// Draws the warning icon before the text: the board's list-below legend.
    let isWarning: Bool

    init(_ text: String, lineLimit: Int? = nil, isWarning: Bool = false) {
        self.text = text
        self.lineLimit = lineLimit
        self.isWarning = isWarning
    }

    var body: some View {
        if isWarning {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3) {
                PVIcon(.warning, size: PVTypeScale.caption)
                    .foregroundStyle(PVColor.warning)
                caption
            }
        } else {
            caption
        }
    }

    private var caption: some View {
        Text(verbatim: text)
            .font(PVFont.body(size: PVTypeScale.caption))
            .foregroundStyle(PVColor.textMuted)
            .lineLimit(lineLimit)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .help(lineLimit == nil ? "" : text)
    }
}
