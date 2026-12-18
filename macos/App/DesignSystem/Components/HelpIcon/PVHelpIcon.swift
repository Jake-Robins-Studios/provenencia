import SwiftUI

/// A small muted icon that explains itself. Tab reaches it; Space or a click
/// opens `help` in a small card below it, Escape or a click outside closes it;
/// hover shows the same text as a tooltip; VoiceOver reads it as the hint.
/// Beside a section heading or a control that needs a sentence of help. Call
/// sites own `.accessibilityIdentifier`.
struct PVHelpIcon: View {
    private let icon: PVSymbol
    private let label: String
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
        self.icon = icon
        self.label = label.pvString
        self.help = help.pvString
    }

    var body: some View {
        PVIcon(icon, size: Self.iconSize)
            .foregroundStyle(PVColor.textMuted)
            .padding(Self.ringPadding)
            .contentShape(Circle())
            .pvFocusRing(isFocused, cornerRadius: PVRadius.pill)
            .focusable()
            .focusEffectDisabled()
            .focused($isFocused)
            .pvRegionEntryPoint()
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
            .accessibilityLabel(label)
            .accessibilityHint(help)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { toggle() }
            .pvExpandedState(card.isPresented)
    }

    private func toggle() {
        if card.isPresented {
            card.dismiss()
        } else {
            card.present(at: PVContextMenuPlacement.origin(
                belowTriggerWidth: Self.iconFrame, height: Self.iconFrame, edge: cardEdge,
                panelWidth: Self.cardWidth, gap: PVSpacing.space1
            ))
        }
    }
}

#if DEBUG
#Preview("Help icon") {
    PVHelpIcon(icon: .info, label: LocalizedStringResource("Help"), help: LocalizedStringResource("Space, a click or hover shows this sentence."))
        .padding(PVSpacing.space8)
}
#endif
