import SwiftUI

/// The Source date block: two checkboxes above the shared date form (Published date unknown, Date from
/// outside the source) while the host passes a `mark`, then the form, and Clear date under it when the host
/// passes an action. The Source date dialog and the Add and Copy Source sheets draw it, so a change to the
/// date's control lands in all three. Unknown disables the form, Clear date and the second box and keeps
/// what was typed; the rules are `SourceDateMarks`. The form shows its own field errors; the host shows any
/// other line, and decides when Clear date shows and what it does (it unticks both boxes). Identifiers are
/// `<prefix>.unknown`, `<prefix>.supplied` and `<prefix>.clear`.
struct SourceDateEditor: View {
    @Binding var draft: DateValueDraft
    /// The date's mark; nil draws no boxes.
    var mark: Binding<CatalogValueMark?>? = nil
    var accessibilityIdentifierPrefix: String
    var yearFocus: PVFieldFocus? = nil
    /// The boxes' places in the host's Tab order.
    var unknownFocus: PVFieldFocus? = nil
    var suppliedFocus: PVFieldFocus? = nil
    /// Draws Clear date, trailing under the form, while non-nil.
    var onClear: (@MainActor () -> Void)? = nil
    /// Clear date's place in the host's Tab order.
    var clearFocus: PVFieldFocus? = nil

    private var currentMark: CatalogValueMark? { mark?.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space6) {
            if let mark {
                marks(mark)
            }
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
            .disabled(SourceDateMarks.formIsOff(currentMark))
        }
    }

    private func marks(_ mark: Binding<CatalogValueMark?>) -> some View {
        VStack(alignment: .leading, spacing: PVSpacing.space3) {
            PVCheckbox(
                L10n.Sources.sourceDateUnknownLabel,
                description: L10n.Sources.sourceDateUnknownDescription,
                isChecked: box(.unknown, in: mark),
                focus: unknownFocus
            )
            .accessibilityIdentifier("\(accessibilityIdentifierPrefix).unknown")
            PVCheckbox(
                L10n.Sources.sourceDateSuppliedLabel,
                description: SourceDateMarks.waitsForDate(draft, mark: mark.wrappedValue)
                    ? L10n.Sources.sourceDateSuppliedWaiting
                    : L10n.Sources.sourceDateSuppliedDescription,
                isChecked: box(.supplied, in: mark),
                isDisabled: SourceDateMarks.formIsOff(mark.wrappedValue),
                focus: suppliedFocus
            )
            .accessibilityIdentifier("\(accessibilityIdentifierPrefix).supplied")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(L10n.Sources.sourceDateMarksGroup))
    }

    /// A box ticks to its own mark and unticks to none (`SourceDateMarks.ticked`).
    private func box(_ kind: CatalogValueMark, in mark: Binding<CatalogValueMark?>) -> Binding<Bool> {
        Binding(
            get: { mark.wrappedValue == kind },
            set: { mark.wrappedValue = SourceDateMarks.ticked(kind, on: $0) }
        )
    }
}
