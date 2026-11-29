import SwiftUI

/// A small muted icon, or a `PVStatusDot`, that explains itself. Tab reaches it; Space or a click
/// opens `help` in a small card below it, Escape or a click outside closes it;
/// hovering it opens the same card after `hoverDelay`, and the pointer leaving closes a card that
/// hover opened; VoiceOver reads it as the hint.
/// Beside a section heading or a control that needs a sentence of help. Call
/// sites own `.accessibilityIdentifier`.
struct PVHelpIcon: View {
    private enum Glyph {
        case icon(PVSymbol)
        case dot(PVStatusDot.Style)
    }

    private let glyph: Glyph
    private let label: String
    private let help: String
    private let cardEdge: HorizontalEdge

    @State private var card = PVContextMenuState()
    @FocusState private var isFocused: Bool
    /// The pending hover open, cancelled when the pointer leaves.
    @State private var hoverTask: Task<Void, Never>?
    /// The card is up because of hover: it closes when the pointer leaves, and it watches no keys,
    /// so typing in a field is untouched.
    @State private var openedByHover = false

    /// How long the pointer rests on the icon before its card opens.
    static let hoverDelay: Duration = .milliseconds(300)
    /// The icon's side (`PVIcon` size).
    private static let iconSize: CGFloat = 15
    /// Padding around the glyph so the focus ring circles it.
    private static let ringPadding = PVSpacing.space2
    /// The padded icon's side, which the card hangs below.
    private static let iconFrame = iconSize + 2 * ringPadding
    /// A dot's square: the dot centred, the focus ring around it; a ring's hollow centre and its
    /// corners answer hover too.
    static let dotFrame: CGFloat = 24
    /// The board's tooltip width.
    private static let cardWidth: CGFloat = 260

    /// `cardEdge` is the icon edge the card's matching edge lines up with:
    /// `.leading` opens the card rightward, `.trailing` leftward.
    init(
        icon: PVSymbol,
        label: some PVCopy,
        help: some PVCopy,
        cardEdge: HorizontalEdge = .leading
    ) {
        self.cardEdge = cardEdge
        glyph = .icon(icon)
        self.label = label.pvString
        self.help = help.pvString
    }

    /// A status dot in place of the icon. `help` is shown as the card, the tooltip and the VoiceOver
    /// hint; a dot's explanation names fields, so callers pass a built string.
    init(
        dot: PVStatusDot.Style,
        label: some PVCopy,
        help: some PVCopy,
        cardEdge: HorizontalEdge = .leading
    ) {
        self.cardEdge = cardEdge
        glyph = .dot(dot)
        self.label = label.pvString
        self.help = help.pvString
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
            .contentShape(Rectangle())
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
            .onChange(of: card.isPresented) { _, presented in
                if !presented { openedByHover = false }
            }
            .onHover { inside in hover(inside) }
            .onDisappear { hoverTask?.cancel() }
            .pvContextMenu($card, options: PVPopupOptions(keysStayInField: openedByHover)) {
                PVContextMenuPanel(width: Self.cardWidth) {
                    Text(verbatim: help)
                        .font(PVFont.body(size: PVTypeScale.bodySmall))
                        .foregroundStyle(PVColor.textSecondary)
                        .padding(PVSpacing.space4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityHint(help)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { toggle() }
            .pvExpandedState(card.isPresented)
    }

    private func toggle() {
        hoverTask?.cancel()
        if card.isPresented {
            card.dismiss()
        } else {
            openedByHover = false
            present()
        }
    }

    private func present() {
        let x = cardEdge == .leading ? 0 : frameSide - Self.cardWidth
        card.present(at: CGPoint(x: x, y: frameSide + PVSpacing.space1))
    }

    /// Resting on the icon opens the card after `hoverDelay`; leaving closes a card hover opened.
    private func hover(_ inside: Bool) {
        hoverTask?.cancel()
        if inside {
            guard !card.isPresented else { return }
            hoverTask = Task { @MainActor in
                try? await Task.sleep(for: Self.hoverDelay)
                guard !Task.isCancelled, !card.isPresented else { return }
                openedByHover = true
                present()
            }
        } else if openedByHover {
            card.dismiss()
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
