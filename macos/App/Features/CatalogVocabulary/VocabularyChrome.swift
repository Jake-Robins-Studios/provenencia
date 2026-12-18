import SwiftUI

/// The Metadata detail pane's header, shared by its add / locked / editable
/// states: eyebrow with the delete affordance, display title, origin badge
/// beside the mono key, then the key hint. Mints `<prefix>.detail.key` and
/// `<prefix>.delete`.
struct VocabularyPanelHeader: View {
    let eyebrow: LocalizedStringResource
    let title: String
    let origin: String
    let keyText: String
    let keyHint: LocalizedStringResource
    /// Hidden when there is no selection. `canDelete` still disables trash
    /// when GetDeleteImpact reports the row is in use.
    let showsDelete: Bool
    let canDelete: Bool
    let deleteTooltip: LocalizedStringResource
    var deleteAccessibilityLabel: String? = nil
    let identifierPrefix: String
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space5) {
            HStack(alignment: .top, spacing: PVSpacing.space5) {
                Text(eyebrow)
                    .pvMicroCaps()
                    .foregroundStyle(PVColor.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if showsDelete {
                    PVIconButton(.trash, label: deleteTooltip, size: .sm, tone: .danger) {
                        onDelete()
                    }
                    .disabled(!canDelete)
                    .accessibilityLabel(
                        deleteAccessibilityLabel.map { Text(verbatim: $0) } ?? Text(deleteTooltip)
                    )
                    .accessibilityIdentifier("\(identifierPrefix).delete")
                }
            }
            HStack(alignment: .center, spacing: PVSpacing.space5) {
                Text(title)
                    .font(PVFont.display(size: PVTypeScale.h2))
                    .foregroundStyle(PVColor.textDisplay)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: PVSpacing.space5) {
                OriginBadge(origin: origin)
                Text(keyText)
                    .font(PVFont.mono(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textSecondary)
                    .accessibilityIdentifier("\(identifierPrefix).detail.key")
            }
            Text(keyHint)
                .font(PVFont.body(size: PVTypeScale.micro, italic: true))
                .foregroundStyle(PVColor.textMuted)
        }
    }
}

/// A micro-caps label over its content — the locked detail's reading layout.
struct VocabularyLabeledSection<Content: View>: View {
    let label: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space2) {
            Text(label)
                .pvMicroCaps()
                .foregroundStyle(PVColor.textMuted)
            content
        }
        .accessibilityElement(children: .combine)
    }
}

extension VocabularyLabeledSection where Content == Text {
    /// A section whose body is `text` in body-small secondary, or a dash when `text` is empty.
    init(label: LocalizedStringResource, text: String) {
        self.init(label: label) {
            Text(verbatim: text.isEmpty ? "—" : text)
                .font(PVFont.body(size: PVTypeScale.bodySmall))
                .foregroundStyle(PVColor.textSecondary)
        }
    }
}

/// The add/edit form's action row: primary submit beside a ghost secondary
/// (cancel while adding, revert while editing — the caller decides the words
/// and the work). Mints `<prefix>.form.submit` and `<prefix>.form.secondary`.
struct VocabularyFormActions: View {
    let primaryLabel: LocalizedStringResource
    let secondaryLabel: LocalizedStringResource
    let isSaving: Bool
    let canSubmit: Bool
    let isSecondaryDisabled: Bool
    let identifierPrefix: String
    let onPrimary: () -> Void
    let onSecondary: () -> Void

    var body: some View {
        HStack(spacing: PVSpacing.space5) {
            PVButton(primaryLabel, variant: .primary, loading: isSaving) {
                onPrimary()
            }
            .disabled(!canSubmit)
            .accessibilityIdentifier("\(identifierPrefix).form.submit")
            PVButton(secondaryLabel, variant: .ghost) {
                onSecondary()
            }
            .disabled(isSecondaryDisabled)
            .accessibilityIdentifier("\(identifierPrefix).form.secondary")
        }
    }
}
