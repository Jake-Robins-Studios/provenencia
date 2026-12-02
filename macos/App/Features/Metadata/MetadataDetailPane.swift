import SwiftUI

/// The right pane of `MetadataView`: the add-field form, a selected
/// field's detail (editable for `user` / `provenencia`, locked read-only for
/// `plugin:…`), or an empty prompt when nothing is selected — S2-02 §3.2/3.3.
struct MetadataDetailPane: View {
    @Environment(WorkspaceNavigation.self) private var navigation
    @Bindable var model: MetadataModel
    @FocusState private var focus: Field?

    /// The form's fields that take focus from outside (Keep editing on the unsaved-work confirm).
    private enum Field: Hashable {
        case label
    }

    var body: some View {
        ScrollView {
            content
        }
        .background(PVColor.surfaceCard)
        .accessibilityIdentifier("metadata.detail")
    }

    @ViewBuilder
    private var content: some View {
        if model.isAdding {
            panel(isLocked: false)
        } else if model.selectedField != nil {
            panel(isLocked: model.isSelectedFieldLocked)
        } else {
            PVEmptyState(
                icon: .tag,
                title: L10n.Metadata.panelEmptyTitle,
                message: L10n.string(L10n.Metadata.panelEmptyBody),
                compact: true
            )
            .padding(PVSpacing.space9)
        }
    }

    private func panel(isLocked: Bool) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space7) {
            panelHeader
            if model.deleteImpact.request == nil, let deleteError = model.deleteError {
                PVCallout(tone: .danger, message: deleteError)
                    .accessibilityIdentifier("metadata.deleteError")
            }
            if isLocked {
                lockedBody
            } else {
                form
            }
        }
        .padding(PVSpacing.space8)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Force a fresh subtree when switching add / view / edit so form
        // bindings are not reused across modes that no longer own a draft.
        .id(panelIdentity)
    }

    private var panelIdentity: String {
        switch model.mode {
        case .empty: "empty"
        case .adding: "adding"
        case .viewing(let id): "viewing-\(id)"
        case .editing(let id): "editing-\(id)"
        }
    }

    // MARK: Header (shared by add / locked / editable)

    private var panelHeader: some View {
        VocabularyPanelHeader(
            eyebrow: model.isAdding ? L10n.Metadata.detailEyebrowNewField : L10n.Metadata.detailEyebrowField,
            title: panelTitle,
            origin: model.isAdding ? CatalogOrigin.user : (model.selectedField?.origin ?? CatalogOrigin.user),
            keyText: panelKey,
            keyHint: model.isAdding ? L10n.Metadata.keyHintAdd : L10n.Metadata.keyHintEdit,
            showsDelete: model.showsDelete,
            canDelete: model.canDeleteSelectedField,
            deleteTooltip: model.deleteTooltip,
            deleteAccessibilityLabel: model.deleteAccessibilityLabel,
            identifierPrefix: "metadata",
            onDelete: { Task { await model.askDelete() } }
        )
    }

    private var panelTitle: String {
        if model.isAdding {
            let label = model.form.label.trimmingCharacters(in: .whitespacesAndNewlines)
            return label.isEmpty ? L10n.string(L10n.Metadata.detailEyebrowNewField) : label
        }
        return model.selectedField?.label ?? ""
    }

    private var panelKey: String {
        if model.isAdding {
            let key = model.draftKey
            return key.isEmpty ? "—" : key
        }
        return model.selectedField?.key ?? ""
    }

    // MARK: Locked (plugin) detail

    @ViewBuilder
    private var lockedBody: some View {
        if let field = model.selectedField {
            VStack(alignment: .leading, spacing: PVSpacing.space7) {
                PVCallout(tone: .neutral, icon: .lock, message: lockedNote(for: field), compact: true)
                VocabularyLabeledSection(label: L10n.Metadata.dataTypeSectionLabel) {
                    Text(CatalogFieldDataType.label(for: field.dataType))
                        .font(PVFont.body(size: PVTypeScale.bodySmall))
                        .foregroundStyle(PVColor.textPrimary)
                }
                VocabularyLabeledSection(label: L10n.Metadata.descriptionSectionLabel, text: field.description)
                VocabularyLabeledSection(label: L10n.Metadata.unknownTextSectionLabel, text: field.unknownText)
                    .accessibilityIdentifier("metadata.detail.unknownText")
            }
            .padding(.top, PVSpacing.space7)
            .overlay(alignment: .top) {
                PVDivider()
            }
        }
    }

    private func lockedNote(for field: CatalogMetadataField) -> String {
        L10n.Metadata.lockedNotePlugin(pluginID: CatalogOrigin.pluginID(from: field.origin))
    }

    // MARK: Add / editable form

    private var dataTypeOptions: [PVSelectOption] {
        [
            PVSelectOption(value: CatalogFieldDataType.text, label: L10n.string(L10n.Metadata.dataTypeText)),
            PVSelectOption(value: CatalogFieldDataType.url, label: L10n.string(L10n.Metadata.dataTypeUrl)),
        ]
    }

    /// `panel(isLocked: false)` is only reached in `.adding` / `.editing`; typing writes
    /// `model.form`, which opens the draft on the first change.
    private var form: some View {
        let typed = $model.form
        return VStack(alignment: .leading, spacing: PVSpacing.space7) {
            PVField(label: L10n.Metadata.formLabel, error: model.draft.error, marker: .required) {
                PVInput(
                    text: typed.label,
                    prompt: model.isAdding ? L10n.Metadata.formLabelPlaceholder : nil,
                    isInvalid: model.draft.error != nil,
                    focus: PVFieldFocus($focus, equals: .label)
                )
                .accessibilityIdentifier("metadata.form.label")
            }
            PVField(label: L10n.Metadata.formDataType, hint: model.isAdding ? L10n.Metadata.formDataTypeHint : L10n.Metadata.formDataTypeImmutableHint) {
                if model.isAdding {
                    PVSelect(selection: typed.dataType, options: dataTypeOptions)
                        .accessibilityIdentifier("metadata.form.dataType")
                } else {
                    Text(CatalogFieldDataType.label(for: model.form.dataType))
                        .font(PVFont.body(size: PVTypeScale.body))
                        .foregroundStyle(PVColor.textPrimary)
                        .accessibilityIdentifier("metadata.form.dataType.readonly")
                }
            }
            PVField(label: L10n.Metadata.formDescription, hint: L10n.Metadata.formDescriptionHint) {
                PVInput(text: typed.description, prompt: model.isAdding ? L10n.Metadata.formDescriptionPlaceholder : nil)
                    .accessibilityIdentifier("metadata.form.description")
            }
            PVField(label: L10n.Metadata.formUnknownText, hint: L10n.Metadata.formUnknownTextHint) {
                PVInput(text: typed.unknownText, prompt: model.isAdding ? L10n.Metadata.formUnknownTextPlaceholder : nil)
                    .accessibilityIdentifier("metadata.form.unknownText")
            }
            VocabularyFormActions(
                primaryLabel: primaryLabel,
                secondaryLabel: secondaryLabel,
                isSaving: model.draft.isSaving,
                canSubmit: model.canSubmit,
                isSecondaryDisabled: model.draft.isSaving || (!model.isAdding && !model.isDirty),
                identifierPrefix: "metadata",
                onPrimary: {
                    // Read now: where the researcher is when Save is pressed.
                    let page = navigation.currentLocation
                    Task {
                        if let location = await model.submit() {
                            navigation.goAfterSave(from: page, to: location)
                        }
                    }
                },
                onSecondary: { secondaryAction() }
            )
        }
        .pvShowsOnRequest(model.draft.showRequest, focus: PVFieldFocus($focus, equals: .label))
        .padding(.top, PVSpacing.space7)
        .overlay(alignment: .top) {
            PVDivider()
        }
    }

    private var primaryLabel: LocalizedStringResource {
        if model.draft.isSaving { return L10n.Metadata.saveSaving }
        return model.isAdding ? L10n.Metadata.addField : L10n.Metadata.saveChanges
    }

    private var secondaryLabel: LocalizedStringResource {
        model.isAdding ? L10n.Metadata.cancel : L10n.Metadata.revert
    }

    private func secondaryAction() {
        if model.isAdding {
            model.cancelAdd()
        } else {
            model.revertEdit()
        }
    }
}
