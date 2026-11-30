import SwiftUI

/// A button that opens an action menu below itself. It is a `PVButton` (title, variant, size, icon,
/// `iconOnly`, `focus`) that owns the menu's state: its action toggles the menu, and the keys,
/// dismissal and rows are `.pvActionMenu`'s. `menuEdge` is the button edge the menu's matching edge
/// lines up with: `.leading` opens the menu rightward, `.trailing` leftward. `width` is the panel's width.
///
/// The menu's identifier is `<accessibilityIdentifier>.menu`. A caller owns nothing else: it passes
/// the items, and each item's action runs after the menu closes.
struct PVMenuButton: View {
    private let title: any PVCopy
    private let variant: PVButtonVariant
    private let size: PVControlSize
    private let icon: PVSymbol?
    private let iconOnly: Bool
    private let focus: PVFieldFocus?
    private let menuEdge: HorizontalEdge
    private let width: CGFloat
    private let accessibilityIdentifier: String
    private let items: [PVActionMenuItem]

    @State private var menu = PVContextMenuState()
    @State private var buttonSize = CGSize.zero

    init(
        _ title: some PVCopy,
        variant: PVButtonVariant = .secondary,
        size: PVControlSize = .md,
        icon: PVSymbol? = nil,
        iconOnly: Bool = false,
        focus: PVFieldFocus? = nil,
        menuEdge: HorizontalEdge = .leading,
        width: CGFloat = PVContextMenuPanel<EmptyView>.defaultWidth,
        accessibilityIdentifier: String,
        items: [PVActionMenuItem]
    ) {
        self.title = title
        self.variant = variant
        self.size = size
        self.icon = icon
        self.iconOnly = iconOnly
        self.focus = focus
        self.menuEdge = menuEdge
        self.width = width
        self.accessibilityIdentifier = accessibilityIdentifier
        self.items = items
    }

    var body: some View {
        PVButton(title, variant: variant, size: size, icon: icon, iconOnly: iconOnly, focus: focus) {
            toggle()
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { buttonSize = $0 }
        .accessibilityIdentifier(accessibilityIdentifier)
        .pvExpandedState(menu.isPresented)
        .pvActionMenu(
            $menu,
            width: width,
            accessibilityIdentifier: "\(accessibilityIdentifier).menu",
            items: items
        )
    }

    private func toggle() {
        if menu.isPresented {
            menu.dismiss()
            return
        }
        menu.present(at: Self.menuOrigin(buttonSize: buttonSize, controlSize: size, edge: menuEdge, panelWidth: width))
    }

    /// Where the menu hangs: below the button's control height (`PVButton` frames every variant but
    /// `link` to it; a link is as tall as its text), on `edge`, for a panel `panelWidth` wide.
    static func menuOrigin(
        buttonSize: CGSize, controlSize: PVControlSize, edge: HorizontalEdge,
        panelWidth: CGFloat = PVContextMenuPanel<EmptyView>.defaultWidth
    ) -> CGPoint {
        PVContextMenuPlacement.origin(
            belowTriggerWidth: buttonSize.width, height: max(buttonSize.height, controlSize.height), edge: edge,
            panelWidth: panelWidth, gap: 0
        )
    }
}

#if DEBUG
#Preview("Menu button") {
    HStack(spacing: PVSpacing.space8) {
        PVMenuButton(
            LocalizedStringResource("Clear"), variant: .link, size: .sm, menuEdge: .leading,
            accessibilityIdentifier: "preview.menuButton.leading",
            items: [PVActionMenuItem(title: LocalizedStringResource("One")), PVActionMenuItem(title: LocalizedStringResource("Two"))]
        )
        Spacer()
        PVMenuButton(
            LocalizedStringResource("More"), variant: .ghost, size: .sm, icon: .ellipsis, iconOnly: true, menuEdge: .trailing,
            accessibilityIdentifier: "preview.menuButton.trailing",
            items: [PVActionMenuItem(title: LocalizedStringResource("One")), PVActionMenuItem(title: LocalizedStringResource("Two"))]
        )
    }
    .padding(PVSpacing.space8)
    .frame(width: 400, height: 200, alignment: .top)
}
#endif
