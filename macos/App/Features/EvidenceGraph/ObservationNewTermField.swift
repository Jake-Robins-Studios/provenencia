import SwiftUI

/// The field a new term is typed in: its label, a required star, and the draft's error. The New term sheet
/// and the Connect sheet both show it, each over its own `ObservationNewTermDraft`; typing clears the error.
/// The host gives the field's focus handle, so Tab has its order in the host's form.
struct ObservationNewTermField: View {
    @Binding var draft: ObservationNewTermDraft
    let label: LocalizedStringResource
    var placeholder: LocalizedStringResource?
    let focus: PVFieldFocus

    var body: some View {
        PVField(label: label, error: draft.error, marker: .required) {
            PVInput(
                text: Binding(
                    get: { draft.label },
                    set: {
                        draft.label = $0
                        draft.error = nil
                    }
                ),
                prompt: placeholder,
                isInvalid: draft.error != nil,
                focus: focus
            )
        }
    }
}
