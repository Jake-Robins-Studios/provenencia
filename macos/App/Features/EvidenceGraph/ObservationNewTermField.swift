import SwiftUI

/// The field a new term is typed in: its label, a required star, and the draft's error. The New term sheet
/// and the Connect sheet both show it, each over its own `ObservationNewTermDraft`; typing clears the error.
/// The host gives the field's focus handle, so Tab has its order in the host's form.
///
/// Each keystroke writes the draft once (S19-37Q): both sheets host it through a binding whose getter
/// reads the sheet captured when the view last drew, so a second write would read that old draft and
/// put the old label back.
struct ObservationNewTermField: View {
    @Binding var draft: ObservationNewTermDraft
    let label: LocalizedStringResource
    var placeholder: LocalizedStringResource?
    let focus: PVFieldFocus

    var body: some View {
        PVField(label: label, error: draft.error, marker: .required) {
            PVInput(
                text: Self.typing(into: $draft),
                prompt: placeholder,
                isInvalid: draft.error != nil,
                focus: focus
            )
        }
    }

    /// The field's text over `draft`: typing sets the label and clears the error in one write.
    static func typing(into draft: Binding<ObservationNewTermDraft>) -> Binding<String> {
        Binding(
            get: { draft.wrappedValue.label },
            set: { draft.wrappedValue.type($0) }
        )
    }
}
