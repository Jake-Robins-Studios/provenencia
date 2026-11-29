import SwiftUI

/// The Source date block: the shared date form, and Clear date under it when the host passes an action. The
/// Source date dialog and the Add and Copy Source sheets draw it, so a change to the date's control lands in
/// all three; S15-42's marks control (No date, Supplied) joins it beside Clear date. The form shows its own
/// field errors; the host shows any other line, and decides when Clear date shows and what it does. Clear
/// date is `<prefix>.clear`.
struct SourceDateEditor: View {
    @Binding var draft: DateValueDraft
    var accessibilityIdentifierPrefix: String
    var yearFocus: PVFieldFocus? = nil
    /// Draws Clear date, trailing under the form, while non-nil.
    var onClear: (@MainActor () -> Void)? = nil
    /// Clear date's place in the host's Tab order.
    var clearFocus: PVFieldFocus? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space3) {
            DateValueEditorForm(
                draft: $draft,
                accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
                yearFocus: yearFocus
            )
            if let onClear {
                HStack {
                    Spacer(minLength: 0)
                    PVButton(L10n.Sources.sourceDateClear, variant: .ghost, size: .sm, icon: .trash, focus: clearFocus) {
                        onClear()
                    }
                    .accessibilityIdentifier("\(accessibilityIdentifierPrefix).clear")
                }
            }
        }
    }
}
