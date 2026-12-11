import SwiftUI

/// The New term sheet's one field: the term's label, which the open row's picker had typed.
struct EvidenceGraphNewTermForm: View {
    @Bindable var model: EvidenceGraphModel
    /// The sheet the form shows: the open one, or the one still animating away.
    let shown: EvidenceGraphSheet?
    @FocusState private var focus: Field?

    private enum Field: Hashable { case label }

    var body: some View {
        let draft = shown?.newTermDraft
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            PVField(label: L10n.EvidenceGraph.newTermField, error: draft?.error, marker: .required) {
                PVInput(
                    text: Binding(
                        get: { draft?.label ?? "" },
                        set: {
                            model.sheet?.newTermDraft?.label = $0
                            model.sheet?.newTermDraft?.error = nil
                        }
                    ),
                    isInvalid: draft?.error != nil,
                    focus: PVFieldFocus($focus, equals: .label, in: [.label])
                )
            }
        }
    }
}
