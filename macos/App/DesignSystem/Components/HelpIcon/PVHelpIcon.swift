import SwiftUI

/// A small muted icon, or a `PVStatusDot`, that explains itself. Tab reaches it; Space or a click
/// opens `help` in a small card below it, Escape or a click outside closes it;
/// hover shows the same text as a tooltip; VoiceOver reads it as the hint.
/// Beside a section heading or a control that needs a sentence of help. Call
/// sites own `.accessibilityIdentifier`.
struct PVHelpIcon: View {
    private enum Glyph {
        case icon(PVSymbol)
        case dot(PVStatusDot.Style)
    }

    private let glyph: Glyph
    private let label: LocalizedStringResource
    private let help: String
    private let cardEdge: HorizontalEdge

    @State private var card = PVContextMenuState()
    @FocusState private var isFocused: Bool

    /// The icon's side (`PVIcon` size).
    private static let iconSize: CGFloat = 15
    /// Padding around the glyph so the focus ring circles it.
    private static let ringPadding = PVSpacing.space2
    /// The padded icon's side, which the card hangs below.
    private static let iconFrame = iconSize + 2 * ringPadding
    /// A dot's square: the dot centred, the focus ring around it.
    private static let dotFrame: CGFloat = 20
    /// The board's tooltip width.
    private static let cardWidth: CGFloat = 260

    /// `cardEdge` is the icon edge the card's matching edge lines up with:
    /// `.leading` opens the card rightward, `.trailing` leftward.
    init(
        icon: PVSymbol,
        label: LocalizedStringResource,
        help: LocalizedStringResource,
        cardEdge: HorizontalEdge = .leading
    ) {
        self.cardEdge = cardEdge
        glyph = .icon(icon)
        self.label = label
        self.help = L10n.string(help)
    }

    /// A status dot in place of the icon. `help` is a built string (a dot's explanation names fields),
    /// shown as the card, the tooltip and the VoiceOver hint.
    init(
        dot: PVStatusDot.Style,
        label: LocalizedStringResource,
        help: String,
        cardEdge: HorizontalEdge = .leading
    ) {
        self.cardEdge = cardEdge
        glyph = .dot(dot)
        self.label = label
        self.help = help
    }

    /// The glyph's frame: the padded icon, or the dot's square.
    private var frameSide: CGFloat {
        switch glyph {
        case .icon: Self.iconFrame
        case .dot: Self.dotFrame
        }
    }

    @ViewBuilder
    private var glyphView: some View {
        switch glyph {
        case .icon(let icon):
            PVIcon(icon, size: Self.iconSize)
                .foregroundStyle(PVColor.textMuted)
                .padding(Self.ringPadding)
        case .dot(let style):
            PVStatusDot(style: style)
                .frame(width: Self.dotFrame, height: Self.dotFrame)
        }
    }

    var body: some View {
        glyphView
            .contentShape(Circle())
            .pvFocusRing(isFocused, cornerRadius: PVRadius.pill)
            .focusable()
            .focusEffectDisabled()
            .focused($isFocused)
            .onTapGesture { toggle() }
            .onKeyPress(.space) {
                toggle()
                return .handled
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { card.dismiss() }
            }
            .help(card.isPresented ? "" : help)
            .pvContextMenu($card) {
                PVContextMenuPanel(width: Self.cardWidth) {
                    Text(verbatim: help)
                        .font(PVFont.body(size: PVTypeScale.bodySmall))
                        .foregroundStyle(PVColor.textSecondary)
                        .padding(PVSpacing.space4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(L10n.string(label))
            .accessibilityHint(help)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { toggle() }
            .pvExpandedState(card.isPresented)
    }

    private func toggle() {
        if card.isPresented {
            card.dismiss()
        } else {
            let x = cardEdge == .leading ? 0 : frameSide - Self.cardWidth
            card.present(at: CGPoint(x: x, y: frameSide + PVSpacing.space1))
        }
    }
}

#if DEBUG
#Preview("Help icon") {
    PVHelpIcon(icon: .info, label: LocalizedStringResource("Help"), help: LocalizedStringResource("Space, a click or hover shows this sentence."))
        .padding(PVSpacing.space8)
}

#Preview("Help dots") {
    HStack(spacing: PVSpacing.space7) {
        PVHelpIcon(dot: .solid(PVColor.danger), label: LocalizedStringResource("Help"), help: "Needed for the citation.")
        PVHelpIcon(dot: .ring(PVColor.warning), label: LocalizedStringResource("Help"), help: "Needed for the citation. Or fill in Author.")
        PVHelpIcon(dot: .quiet, label: LocalizedStringResource("Help"), help: "Used in the citation if filled.")
    }
    .padding(PVSpacing.space8)
}
#endif
