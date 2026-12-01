import SwiftUI

/// Credibility assessment: grade chips, argument, save/cancel.
struct SourcePageCredibilityView: View {
    @Bindable var model: SourcePageModel
    private enum Field: Hashable { case editor }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space5) {
            PVSectionHeader(
                title: L10n.Sources.credibilityHeading,
                aside: {
                    Text(
                        model.credibility.hasSavedAssessment
                            ? L10n.Sources.credibilityHint
                            : L10n.Sources.credibilityHintUnset
                    )
                    .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(2)
                }
            )

            PVChipGroup(style: .loose, spacing: PVSpacing.space4) {
                ForEach(model.credibility.grades, id: \.id) { grade in
                    PVChip(
                        text: grade.label,
                        isSelected: model.credibility.selectedKey == grade.key,
                        tone: CatalogCredibility.chipTone(for: grade.key),
                        isDashed: CatalogCredibility.isDashedUnset(
                            key: grade.key,
                            hasSavedAssessment: model.credibility.hasSavedAssessment,
                            draftKey: model.credibility.selectedKey
                        ),
                        action: { model.credibility.selectDraft(key: grade.key) }
                    )
                    .accessibilityIdentifier("sources.page.credibility.\(grade.key)")
                }
            }
            .accessibilityIdentifier("sources.page.credibility.grades")

            PVTextArea(
                text: $model.credibility.argument,
                lineLimit: 2...12,
                prompt: L10n.Sources.credibilityArgumentPlaceholder,
                focus: PVFieldFocus($focus, equals: .editor),
                accessibilityLabel: L10n.Sources.credibilityArgumentPlaceholder
            )
            .accessibilityIdentifier("sources.page.credibility.argument")
            .pvShowsOnRequest(
                model.credibility.draft.showRequest,
                focus: PVFieldFocus($focus, equals: .editor)
            )

            HStack(spacing: PVSpacing.space4) {
                PVInlineEditActions(
                    isSaving: model.credibility.isSaving,
                    saveLabel: L10n.Sources.saveAssessment,
                    cancelLabel: L10n.Sources.cancelEdit,
                    saveDisabled: !model.credibility.draft.isDirty,
                    showsCancel: model.credibility.draft.isDirty,
                    accessibilityIdentifierPrefix: "sources.page.credibility",
                    onSave: { Task { await model.credibility.save() } },
                    onCancel: { model.credibility.cancel() }
                )

                if !model.credibility.draft.isDirty {
                    Text(
                        model.credibility.hasSavedAssessment
                            ? L10n.Sources.credibilitySavedStatus
                            : L10n.Sources.credibilityUnsavedStatus
                    )
                    .font(PVFont.body(size: PVTypeScale.caption, italic: true))
                    .foregroundStyle(PVColor.textFaint)
                }
            }
        }
    }
}
