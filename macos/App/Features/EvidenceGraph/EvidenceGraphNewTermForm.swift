import SwiftUI

/// The New term sheet's one field: the term's label, which the open row's picker had typed.
struct EvidenceGraphNewTermForm: View {
    @Bindable var model: EvidenceGraphModel
    /// The sheet the form shows: the open one, or the one still animating away.
    let shown: EvidenceGraphSheet?
    @FocusState private var focus: Field?

    private enum Field: Hashable { case label }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            ObservationNewTermField(
                draft: Binding(
                    get: { shown?.newTermDraft ?? ObservationNewTermDraft(propertyID: "") },
                    set: { model.sheet?.newTermDraft = $0 }
                ),
                label: L10n.EvidenceGraph.newTermField,
                focus: PVFieldFocus($focus, equals: .label, in: [.label])
            )
        }
    }
}
