import SwiftUI

/// The value sheet's body: the name or date editor the app already has (a picture's is
/// ``EvidenceGraphPictureForm``), the Negative checkbox where the Property takes one, and the
/// write's error in a danger callout. It edits the open row's draft
/// through the controller's setters and holds no value of its own; the cursor goes to the editor's
/// first field when the sheet appears.
struct EvidenceGraphRowValueForm: View {
    let model: EvidenceGraphModel
    /// The sheet the form shows: the open one, or the one still animating away.
    let shown: EvidenceGraphSheet?
    @FocusState private var focus: Field?

    private enum Field: Hashable { case form, year }

    private var entry: EvidenceCardEntryController { model.entry }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            switch shown?.rowValue?.kind {
            case .name:
                PVValueBox {
                    NameValueEditorForm(
                        draft: nameBinding,
                        accessibilityIdentifierPrefix: "evidenceGraph.rowValue.name",
                        formFocus: PVFieldFocus($focus, equals: .form)
                    )
                }
            case .date:
                DateValueEditorForm(
                    draft: dateBinding,
                    accessibilityIdentifierPrefix: "evidenceGraph.rowValue.date",
                    yearFocus: PVFieldFocus($focus, equals: .year)
                )
            case .depiction:
                EvidenceGraphPictureForm(model: model)
            case nil:
                EmptyView()
            }
            // A picture keeps its saved polarity: the sheet offers no Negative.
            if entry.offersNegative, shown?.rowValue?.kind != .depiction {
                PVCheckbox(L10n.EvidenceGraph.rowNegative, isChecked: negativeBinding)
                    .accessibilityHint(Text(L10n.EvidenceGraph.rowNegativeHelp))
                    .accessibilityIdentifier("evidenceGraph.rowValue.negative")
            }
            if let error = entry.draft.error, shown?.rowValue?.kind != .depiction {
                PVCallout(tone: .danger, message: error)
                    .accessibilityIdentifier("evidenceGraph.rowValue.error")
            }
        }
        .onAppear {
            FocusClaim.claim($focus, shown?.rowValue?.kind == .date ? .year : .form)
        }
    }

    private var nameBinding: Binding<NameValueDraft> {
        Binding(
            get: { entry.draft.value?.values.valueFields.nameDraft ?? .empty() },
            set: { entry.setName($0) }
        )
    }

    private var dateBinding: Binding<DateValueDraft> {
        Binding(
            get: { entry.draft.value?.values.valueFields.dateDraft ?? .empty() },
            set: { entry.setDate($0) }
        )
    }

    private var negativeBinding: Binding<Bool> {
        Binding(get: { entry.isNegative }, set: { entry.setNegative($0) })
    }
}
