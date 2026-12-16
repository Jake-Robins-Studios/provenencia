import SwiftUI

/// The Connect sheet's fields: the term the rule asks for (a Role, a Relationship type), its list ending in
/// New term…, the New term field that row shows in the sheet, and the Citation the connection cites. A
/// refusal shows in a danger callout under the fields, with the choice kept.
struct EvidenceGraphConnectForm: View {
    @Bindable var model: EvidenceGraphModel
    /// The sheet the form shows: the open one, or the one still animating away.
    let shown: EvidenceGraphSheet?
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case term
        case newTerm
    }

    private static let order: [Field] = [.term, .newTerm]

    var body: some View {
        if let draft = shown?.connectDraft {
            let label = LocalizedStringResource(stringLiteral: draft.termProperty.label)
            VStack(alignment: .leading, spacing: PVSpacing.space6) {
                PVField(label: label, hint: L10n.EvidenceGraph.connectCites(citation: draft.citationLine)) {
                    PVComboBox(
                        selection: Binding(
                            get: { draft.values.termID },
                            set: { model.chooseConnectTerm($0) }
                        ),
                        options: model.entry.entry.vocabulary.termComboOptionsByPropertyID[draft.termProperty.id] ?? [],
                        placeholder: L10n.EvidenceGraph.connectTermPlaceholder,
                        isInvalid: false,
                        label: label,
                        accessibilityIdentifierPrefix: "evidenceGraph.connect.term",
                        focus: PVFieldFocus($focus, equals: .term, in: Self.order),
                        onCommit: nil,
                        pinnedOption: PVComboBoxOption(
                            value: Self.newTermValue,
                            label: L10n.string(L10n.EvidenceGraph.rowNewTerm),
                            spokenLabel: L10n.string(L10n.EvidenceGraph.connectNewTermSpoken)
                        ),
                        onPinned: { model.beginConnectNewTerm(typed: $0) },
                        row: { option, query in PVComboBoxPlainRow(option: option, query: query) },
                        emptyText: { _ in "" }
                    )
                    .disabled(draft.isSaving)
                }
                if draft.newTerm != nil {
                    ObservationNewTermField(
                        draft: Binding(
                            get: { shown?.connectDraft?.newTerm ?? ObservationNewTermDraft(propertyID: "") },
                            set: { model.sheet?.connectDraft?.newTerm = $0 }
                        ),
                        label: L10n.EvidenceGraph.connectNewTermField,
                        placeholder: L10n.EvidenceGraph.connectNewTermPlaceholder,
                        focus: PVFieldFocus($focus, equals: .newTerm, in: Self.order)
                    )
                    .disabled(draft.isSaving)
                }
                if let error = draft.error {
                    PVCallout(tone: .danger, message: error)
                        .accessibilityIdentifier("evidenceGraph.connect.error")
                }
            }
            .onAppear { FocusClaim.claim($focus, .term) }
            .onChange(of: draft.newTerm != nil) { _, showing in
                FocusClaim.claim($focus, showing ? .newTerm : .term)
            }
        }
    }

    /// The pinned row's value: it names no term, and the box never writes it to the selection.
    private static let newTermValue = "evidenceGraph.connect.newTerm"
}
