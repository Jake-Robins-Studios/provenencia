import SwiftUI

/// One crumb as a cell `PVBreadcrumbsLayout` measures: an optional leading separator, an optional
/// glyph and the label, cut on its own at the width the layout gives it, with its full text as the
/// tooltip. The separator and the glyph never shrink; the label gives way to an ellipsis.
///
/// Styles: `.muted` for a crumb on the way, `.leaf` for the one the researcher is on. VoiceOver
/// reads the label only, as the separator and the glyph are decoration.
struct PVBreadcrumbLabel: View {
    enum Style { case muted, leaf }

    let text: String
    var style: Style = .muted
    var separator: String?
    var glyph: PVGlyph?

    /// How far a glyph's bottom sits below the text's baseline; the Back / Forward row's section
    /// glyph uses it too, so the two match.
    nonisolated static let glyphBaselineDrop: CGFloat = 3

    private var color: Color {
        style == .leaf ? PVColor.textPrimary : PVColor.textMuted
    }

    private var font: Font {
        switch style {
        case .muted: PVFont.body(size: PVTypeScale.caption)
        case .leaf: PVFont.body(size: PVTypeScale.bodySmall, weight: PVFontWeight.semibold)
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3) {
            if let separator {
                Text(verbatim: separator)
                    .font(PVFont.body(size: PVTypeScale.caption))
                    .foregroundStyle(PVColor.textFaint)
                    .fixedSize()
                    .accessibilityHidden(true)
            }
            HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space2) {
                if let glyph {
                    PVGlyphView(glyph, size: 15)
                        .foregroundStyle(color)
                        .fixedSize()
                        // The icon sits a little below the text's baseline, as the section's does.
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] - Self.glyphBaselineDrop }
                        .accessibilityHidden(true)
                }
                Text(verbatim: text)
                    .font(font)
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .help(Text(verbatim: text))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: PVSpacing.space5) {
        HStack {
            PVBreadcrumbLabel(text: "1881 Census")
            PVBreadcrumbLabel(text: "Default", separator: "›", glyph: .symbol(.network))
            PVBreadcrumbLabel(text: "Citations", style: .leaf, separator: "›")
        }
        PVBreadcrumbLabel(text: "A long crumb that is cut with an ellipsis at its tail", separator: "›")
            .frame(width: 160)
    }
    .padding(PVSpacing.space9)
    .background(PVColor.surfacePage)
}
