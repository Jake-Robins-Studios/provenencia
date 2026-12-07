import SwiftUI

/// The create dialog's fields. It holds its own focus so Tab has its order
/// inside the dialog's window.
struct EvidenceGraphCreateForm: View {
    @Bindable var model: EvidenceGraphModel
    @FocusState private var focus: EvidenceGraphSheet.Field?

    @ViewBuilder
    var body: some View {
        let order = model.sheet?.fields ?? [.label, .description]
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if let kind = model.sheet?.badgeKind {
                let style = PVKindColors(typeKey: kind.rawValue)
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(style.chip)
                        PVMark(kind.markKey, size: 15)
                            .foregroundStyle(style.ink)
                    }
                    .frame(width: 28, height: 28)
                    Text(verbatim: styleTypeLabel(kind))
                        .font(PVFont.mono(size: 10, weight: PVFontWeight.medium))
                        .tracking(1)
                        .textCase(.uppercase)
                        .foregroundStyle(style.ink)
                }
            }
            if let saveError = model.sheet?.form?.saveError {
                PVErrorText(saveError, size: .caption)
            }
            if model.sheet?.isBridge != true {
                PVField(
                    label: L10n.EvidenceGraph.labelField,
                    hint: L10n.EvidenceGraph.workingLabelHint,
                    error: model.sheet?.form?.labelError,
                    marker: .required
                ) {
                    PVInput(
                        text: Binding(
                            get: { model.sheet?.form?.draft.label ?? "" },
                            set: { model.sheet?.form?.draft.label = $0 }
                        ),
                        isInvalid: model.sheet?.form?.labelError != nil,
                        focus: PVFieldFocus($focus, equals: .label, in: order)
                    )
                }
            }
            PVField(label: L10n.EvidenceGraph.descriptionField) {
                PVTextArea(
                    text: Binding(
                        get: { model.sheet?.form?.draft.description ?? "" },
                        set: { model.sheet?.form?.draft.description = $0 }
                    ),
                    focus: PVFieldFocus($focus, equals: .description, in: order)
                )
            }
        }
    }
    private func styleTypeLabel(_ kind: EvidencePrimaryKind) -> String {
        model.typeLabelByKind[kind.rawValue]
            ?? L10n.string(kind.descriptor.copy.graphTool)
    }
}
