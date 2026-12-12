import SwiftUI

/// One Citation in a select's menu: its ref, how many Observations cite it and where it sits on its
/// Artifact on the first line, then its label, then its first transcription lines (or a quiet note
/// that it has none). The Citation step picker and the Move to Citation sheet draw their rows with it.
///
/// Content-agnostic: it takes the words (`CitationLineDisplay.listed(_:)`, `locatorWords(_:)`) and
/// names no feature type. A `badge` sits at the trailing edge of the first line (the row's own Citation
/// reads "Current" in the Move sheet).
struct PVCitationMenuRow: View {
    let text: CitationLineDisplay.ListedText
    /// The locator words ("p. 23 · image 37 · region"); empty shows none.
    let locator: String
    var badge: LocalizedStringResource?

    init(text: CitationLineDisplay.ListedText, locator: String, badge: LocalizedStringResource? = nil) {
        self.text = text
        self.locator = locator
        self.badge = badge
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space4) {
                Text(verbatim: text.ref)
                    .font(PVFont.mono(size: 12, weight: PVFontWeight.semibold))
                    .foregroundStyle(PVColor.textPrimary)
                    .lineLimit(1)
                Text(verbatim: text.observationWords)
                    .font(PVFont.mono(size: 11))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
                Spacer(minLength: PVSpacing.space4)
                if !locator.isEmpty {
                    Text(verbatim: locator)
                        .font(PVFont.mono(size: 11))
                        .foregroundStyle(PVColor.textFaint)
                        .lineLimit(1)
                }
                if let badge {
                    PVBadge(badge)
                }
            }
            if !text.label.isEmpty {
                Text(verbatim: text.label)
                    .font(PVFont.body(size: 13))
                    .foregroundStyle(PVColor.textPrimary)
                    .lineLimit(1)
            }
            if text.transcription.isEmpty {
                Text(L10n.CitationComposer.noTranscriptionLine)
                    .font(PVFont.body(size: 12, italic: true))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(2)
            } else {
                Text(verbatim: text.transcription)
                    .font(PVFont.body(size: 12))
                    .foregroundStyle(PVColor.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, PVSpacing.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
