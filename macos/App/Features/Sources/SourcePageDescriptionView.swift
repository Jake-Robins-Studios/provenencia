import SwiftUI

/// Description section: resting prose or explicit edit/save/cancel.
struct SourcePageDescriptionView: View {
    @Bindable var model: SourcePageModel
    private enum Field: Hashable { case editor }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVSectionHeader(
                title: L10n.Sources.descriptionHeading,
                actions: {
                    if !model.identity.descriptionDraft.isOpen {
                        PVButton(
                            L10n.Sources.editDescription,
                            variant: .ghost,
                            size: .sm,
                            icon: .penLine
                        ) {
                            model.identity.beginEditDescription()
                        }
                        .accessibilityIdentifier("sources.page.description.edit")
                    }
                }
            )

            if model.identity.descriptionDraft.isOpen
                || !model.identity.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            {
                PVInlineEdit(
                    isEditing: model.identity.descriptionDraft.isOpen,
                    isSaving: model.identity.descriptionDraft.isSaving,
                    error: model.identity.descriptionDraft.error,
                    saveLabel: L10n.Sources.saveDescription,
                    cancelLabel: L10n.Sources.cancelEdit,
                    editLabel: L10n.Sources.editDescription,
                    showsEditControl: false,
                    axis: .vertical,
                    accessibilityIdentifierPrefix: "sources.page.description",
                    onEdit: { model.identity.beginEditDescription() },
                    onSave: { Task { await model.identity.saveDescription() } },
                    onCancel: { model.identity.cancelEditDescription() }
                ) {
                    Text(model.identity.description)
                        .font(PVFont.body(size: PVTypeScale.caption, weight: PVFontWeight.regular))
                        .foregroundStyle(PVColor.textMuted)
                        .lineSpacing((PVLineHeight.normal - 1) * PVTypeScale.caption)
                        .frame(maxWidth: PVSpacing.measureProse, alignment: .leading)
                        .accessibilityIdentifier("sources.page.description")
                } editor: {
                    PVTextArea(
                        text: model.identity.descriptionDraft.binding(else: ""),
                        lineLimit: 3...12,
                        prompt: L10n.Sources.descriptionPlaceholder,
                        typography: .bodyLarge,
                        activateOnAppear: true,
                        focus: PVFieldFocus($focus, equals: .editor)
                    )
                    .accessibilityIdentifier("sources.page.description")
                    .pvShowsOnRequest(
                        model.identity.descriptionDraft.showRequest,
                        focus: PVFieldFocus($focus, equals: .editor)
                    )
                    .disabled(model.identity.descriptionDraft.isSaving)
                }
            } else {
                PVEmptyState(
                    icon: .scrollText,
                    title: L10n.Sources.descriptionEmptyTitle,
                    message: L10n.string(L10n.Sources.descriptionEmptyMessage),
                    compact: true
                ) {
                    PVButton(
                        L10n.Sources.editDescription,
                        variant: .primary,
                        size: .sm,
                        icon: .penLine
                    ) {
                        model.identity.beginEditDescription()
                    }
                    .accessibilityIdentifier("sources.page.description.empty.edit")
                }
                .accessibilityIdentifier("sources.page.description.empty")
            }
        }
    }
}
