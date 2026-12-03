import SwiftUI

extension View {
    /// The research label dialog (S17-14), presented while `model` is non-nil. The Conclusion page
    /// sets `model` (Add or the pencil) and adds this one line. A successful save clears `model`;
    /// the page and the lists follow the write's effects.
    /// `onSaved` runs after a confirm that saved or had nothing to save, never after a cancel.
    func researchLabelDialog(
        _ model: Binding<ResearchLabelFormModel?>,
        pageIdentifier: String,
        onSaved: @escaping () -> Void
    ) -> some View {
        modifier(ResearchLabelDialogModifier(model: model, prefix: "\(pageIdentifier).labelDialog", onSaved: onSaved))
    }
}

private struct ResearchLabelDialogModifier: ViewModifier {
    @Binding var model: ResearchLabelFormModel?
    let prefix: String
    let onSaved: () -> Void

    func body(content: Content) -> some View {
        content.pvFormDialog(
            item: $model,
            copy: PVFormDialogCopy(
                title: model?.isEditing == true
                    ? L10n.Conclusions.researchLabelEditTitle
                    : L10n.Conclusions.researchLabelAdd,
                subtitle: L10n.Conclusions.researchLabelSubtitle(section: model?.section ?? .persons),
                confirm: L10n.Conclusions.researchLabelSave,
                cancel: L10n.Conclusions.researchLabelCancel
            ),
            width: 480,
            isRunning: model?.isSaving ?? false,
            isDirty: model?.isDirty ?? false,
            // An empty field saves: it clears the label.
            confirmDisabled: false,
            accessibilityIdentifierPrefix: prefix,
            onConfirm: {
                let saved = await $0.save()
                if saved { onSaved() }
                return saved
            },
            form: { ResearchLabelForm(model: $0, prefix: prefix) }
        )
    }
}

/// The dialog body: the failed-save Callout, then the one field, focused on open.
private struct ResearchLabelForm: View {
    @Bindable var model: ResearchLabelFormModel
    let prefix: String

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if let saveError = model.saveError {
                PVCallout(tone: .danger, message: saveError)
                    .accessibilityIdentifier("\(prefix).error")
            }
            PVField(label: L10n.Conclusions.researchLabelField) {
                PVInput(
                    text: $model.text,
                    prompt: L10n.Conclusions.researchLabelPlaceholder,
                    activateOnAppear: true
                )
                .accessibilityIdentifier("\(prefix).field")
            }
        }
    }
}
