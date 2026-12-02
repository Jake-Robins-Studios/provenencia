import SwiftUI

/// The Source fields of the Add Source and Copy Source sheets, in order: Title, Type with Private beside
/// it (its help behind an info icon), Description, Published date with its two marks above the form and
/// Clear date under it once there is a date. The sheet owns the draft, the two field errors and the save; this view draws them and
/// owns the one display rule for the errors: nothing shows on open; an edit by the researcher to
/// a field makes that field's error follow `draft.validation` (shown when it is empty, cleared when
/// filled), and never shows the other field's error, which only Save shows (the sheet sets both).
/// Once shown, an error clears when its field is filled. The app's own changes to the draft (a sole
/// type filled in, the Copy prefill) change no error. Identifiers are `<prefix>.title`, `.type`,
/// `.date`, `.date.unknown`, `.date.supplied`, `.date.clear`, `.description`, `.private` and `.privateHelp`. The sheet disables it while it
/// saves (`PVFormDialog` does).
struct SourceFields: View {
    /// The width of the Add Source and Copy Source sheets.
    static let dialogWidth: CGFloat = 560

    @Binding var draft: SourcesModel.Draft
    @Binding var titleError: String?
    @Binding var typeError: String?
    let types: [CatalogSourceType]
    let accessibilityIdentifierPrefix: String

    /// The fields Tab moves between here: Description, the date's two boxes, its Year, then Clear date while
    /// there is a date to clear. Under Published date unknown only the first box follows Description (the
    /// form and the second box are off). Title and Type stay outside this order.
    private enum Field: Hashable { case description, dateUnknown, dateSupplied, date, clearDate }
    @FocusState private var focus: Field?

    private var order: [Field] {
        if SourceDateMarks.formIsOff(draft.dateMark) { return [.description, .dateUnknown] }
        let fields: [Field] = [.description, .dateUnknown, .dateSupplied, .date]
        return draft.date.isBlank ? fields : fields + [.clearDate]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            titleField
            typeRow
            PVField(
                label: L10n.Sources.formDescription,
                hint: L10n.Sources.formDescriptionHint
            ) {
                PVTextArea(
                    text: $draft.description,
                    lineLimit: 2...6,
                    focus: PVFieldFocus($focus, equals: .description, in: order)
                )
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).description")
            }
            PVField(
                label: L10n.Sources.formPublishedDate,
                hint: L10n.Sources.formPublishedDateHint,
                error: draft.validation.dateError
            ) {
                SourceDateEditor(
                    draft: $draft.date,
                    mark: $draft.dateMark,
                    accessibilityIdentifierPrefix: "\(accessibilityIdentifierPrefix).date",
                    yearFocus: PVFieldFocus($focus, equals: .date, in: order),
                    unknownFocus: PVFieldFocus($focus, equals: .dateUnknown, in: order),
                    suppliedFocus: PVFieldFocus($focus, equals: .dateSupplied, in: order),
                    onClear: draft.date.isBlank ? nil : clearDate,
                    clearFocus: PVFieldFocus($focus, equals: .clearDate, in: order)
                )
            }
        }
    }

    private func clearDate() {
        draft.clearDate()
        FocusClaim.claim($focus, .date)
    }

    private var titleField: some View {
        PVField(
            label: L10n.Sources.formTitle,
            error: titleError,
            marker: .required
        ) {
            PVInput(
                text: Binding(
                    get: { draft.title },
                    set: { new in
                        guard new != draft.title else { return }
                        draft.title = new
                        let shown = Self.errorsAfterTitleEdit(
                            shown: Errors(title: titleError, type: typeError), validation: draft.validation
                        )
                        titleError = shown.title
                        typeError = shown.type
                    }
                ),
                isInvalid: titleError != nil,
                activateOnAppear: true
            )
            .accessibilityIdentifier("\(accessibilityIdentifierPrefix).title")
        }
    }

    private var typeRow: some View {
        let options = SourceTypeComboRow.options(for: types)
        return HStack(alignment: .pvFieldControl, spacing: PVSpacing.space7) {
            PVField(
                label: L10n.Sources.formType,
                error: typeError,
                marker: .required
            ) {
                PVComboBox(
                    selection: Binding(
                        get: { draft.sourceTypeID },
                        set: { new in
                            guard new != draft.sourceTypeID else { return }
                            draft.sourceTypeID = new
                            let shown = Self.errorsAfterTypeEdit(
                                shown: Errors(title: titleError, type: typeError), validation: draft.validation
                            )
                            titleError = shown.title
                            typeError = shown.type
                        }
                    ),
                    options: options,
                    placeholder: L10n.Sources.typePlaceholder,
                    emptyLabel: options.isEmpty
                        ? L10n.Sources.typePoolEmpty
                        : L10n.Sources.typeNoMatch,
                    isInvalid: typeError != nil,
                    label: L10n.Sources.formType,
                    accessibilityIdentifierPrefix: "\(accessibilityIdentifierPrefix).type"
                ) { option, query in
                    SourceTypeComboRow(
                        type: types.first { $0.id == option.value },
                        option: option,
                        query: query
                    )
                }
            }
            .frame(maxWidth: .infinity)
            HStack(spacing: PVSpacing.space3) {
                PVCheckbox(L10n.Sources.privateSwitch, isChecked: $draft.isPrivate)
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).private")
                PVHelpIcon(
                    icon: .info,
                    label: L10n.Sources.privateHelpLabel,
                    help: L10n.Sources.privateSwitchHelp,
                    cardEdge: .trailing
                )
                .accessibilityIdentifier("\(accessibilityIdentifierPrefix).privateHelp")
            }
            .alignmentGuide(.pvFieldControl) { $0[VerticalAlignment.center] }
        }
    }

    /// The two field errors on screen.
    struct Errors: Equatable {
        var title: String?
        var type: String?
    }

    /// The errors after the researcher edits Title: Title's follows the validation; Type's is cleared
    /// once it is filled and otherwise left as it was (never first shown here).
    static func errorsAfterTitleEdit(shown: Errors, validation: SourcesModel.SourceDraftValidation) -> Errors {
        Errors(title: validation.titleError, type: validation.typeError == nil ? nil : shown.type)
    }

    /// The errors after the researcher edits Type: Type's follows the validation; Title's is cleared
    /// once it is filled and otherwise left as it was (never first shown here).
    static func errorsAfterTypeEdit(shown: Errors, validation: SourcesModel.SourceDraftValidation) -> Errors {
        Errors(title: validation.titleError == nil ? nil : shown.title, type: validation.typeError)
    }
}

#if DEBUG
private struct SourceFieldsPreview: View {
    @State var draft: SourcesModel.Draft
    @State var titleError: String?
    @State var typeError: String?

    init(_ draft: SourcesModel.Draft) {
        _draft = State(initialValue: draft)
    }

    var body: some View {
        SourceFields(
            draft: $draft,
            titleError: $titleError,
            typeError: $typeError,
            types: [
                CatalogSourceType(
                    id: "census", key: "census", origin: "provenencia", label: "Census",
                    description: "A population count."
                ),
            ],
            accessibilityIdentifierPrefix: "sources.add"
        )
        .padding(PVSpacing.space8)
        .frame(width: SourceFields.dialogWidth)
    }
}

private func previewDraft(_ edit: (inout SourcesModel.Draft) -> Void = { _ in }) -> SourcesModel.Draft {
    var draft = SourcesModel.Draft(sourceTypeID: "", title: "")
    edit(&draft)
    return draft
}

#Preview("Blank: the board's frame 1") {
    SourceFieldsPreview(previewDraft())
}

#Preview("Filled, Private: frame 2") {
    SourceFieldsPreview(previewDraft {
        $0.title = "1880 census, Ward 4, Altona"
        $0.sourceTypeID = "census"
        $0.description = "Enumeration district 12"
        $0.isPrivate = true
        $0.date.startYear = 1880
        $0.date.startMonth = 6
        $0.date.startDay = 1
    })
}

#Preview("Date unknown: the box ticked over a typed date") {
    SourceFieldsPreview(previewDraft {
        $0.title = "Letter to Anna"
        $0.sourceTypeID = "census"
        $0.date.startYear = 1880
        $0.dateMark = .unknown
    })
}

#Preview("Month 13: frame 4") {
    SourceFieldsPreview(previewDraft {
        $0.title = "1880 census"
        $0.sourceTypeID = "census"
        $0.date.startYear = 1880
        $0.date.startMonth = 13
    })
}

#Preview("Incomplete date: frame 5") {
    SourceFieldsPreview(previewDraft {
        $0.title = "1880 census"
        $0.sourceTypeID = "census"
        $0.date.phrase = "Spring 1880"
        $0.date.startTZ = "America/Chicago"
        $0.date.showAdvanced = true
    })
}
#endif
