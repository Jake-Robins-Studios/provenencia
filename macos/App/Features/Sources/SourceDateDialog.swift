import SwiftUI

extension View {
    /// The Source date dialog, presented while `model` is non-nil. The Source page sets `model`
    /// (Add or Edit date) and adds this one line. A successful save clears `model`.
    func sourceDateDialog(_ model: Binding<SourceDateFormModel?>) -> some View {
        modifier(SourceDateDialogModifier(model: model))
    }
}

private struct SourceDateDialogModifier: ViewModifier {
    @Binding var model: SourceDateFormModel?

    func body(content: Content) -> some View {
        content.pvFormDialog(
            item: $model,
            copy: PVFormDialogCopy(
                title: L10n.Sources.sourceDateDialogTitle,
                subtitle: L10n.Sources.sourceDateDialogSubtitle,
                confirm: L10n.Sources.sourceDateSave,
                cancel: L10n.Sources.cancelAction
            ),
            width: SourceDateForm.dialogWidth,
            isRunning: model?.isSaving ?? false,
            isDirty: model?.isDirty ?? false,
            confirmDisabled: !(model?.canSave ?? false),
            accessibilityIdentifierPrefix: "sources.page.sourceDate",
            onConfirm: { await $0.save() },
            form: { SourceDateForm(model: $0) }
        )
    }
}

/// The dialog body: the refused-date Callout and the shared date block, whose Clear date shows while the
/// form holds a date.
private struct SourceDateForm: View {
    /// The date dialog is narrower than the Add Source sheet: the form fits it.
    static let dialogWidth: CGFloat = 520

    @Bindable var model: SourceDateFormModel
    private enum Field: Hashable { case unknown, supplied, year }
    @FocusState private var focus: Field?

    /// The key loop: off, only the Unknown box; otherwise both boxes and the Year.
    private var order: [Field] {
        SourceDateMarks.formIsOff(model.mark) ? [.unknown] : [.unknown, .supplied, .year]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if let saveError = model.saveError {
                PVCallout(tone: .danger, message: saveError, announces: true)
                    .accessibilityIdentifier("sources.page.sourceDate.error")
            }
            VStack(alignment: .leading, spacing: PVSpacing.space3) {
                SourceDateEditor(
                    draft: $model.draft,
                    mark: $model.mark,
                    accessibilityIdentifierPrefix: "sources.page.sourceDate",
                    yearFocus: PVFieldFocus($focus, equals: .year, in: order),
                    unknownFocus: PVFieldFocus($focus, equals: .unknown, in: order),
                    suppliedFocus: PVFieldFocus($focus, equals: .supplied, in: order),
                    onClear: clearAction
                )
                if model.clears {
                    // Announced: Clear date changes the form without moving focus.
                    PVCallout(
                        message: L10n.string(L10n.Sources.sourceDateClearsCaption),
                        compact: true,
                        announces: true
                    )
                    .accessibilityIdentifier("sources.page.sourceDate.clearsCaption")
                }
            }
        }
        // Opened on an unknown date the form is off, so the first box takes focus.
        .onAppear {
            FocusClaim.claim($focus, SourceDateMarks.formIsOff(model.mark) ? .unknown : .year)
        }
    }

    /// Clear date, while the form holds a date.
    private var clearAction: (@MainActor () -> Void)? {
        guard !model.draft.isBlank else { return nil }
        return {
            model.clear()
            FocusClaim.claim($focus, .year)
        }
    }
}
