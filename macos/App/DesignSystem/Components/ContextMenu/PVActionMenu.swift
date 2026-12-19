import SwiftUI

// Action menus, in three layers over `PVContextMenu`.
//
// Items: `PVActionMenuItem` lists are written once. `PVActionMenuRows` draws
// them as menu rows (indexes follow position), and `PVActionMenuItem.keyboard`
// gives the menu keyboard its titles and which rows are disabled.
//
// Menu: `.pvActionMenu` is the one recipe for an action menu on any view: its
// keyboard state, its seed on open and when its rows change while open, its panel and rows. The keys skip disabled
// rows, and it closes through `.pvPopup`. A menu opened from a button is one
// `PVMenuButton`, which owns the state and hangs the menu below itself; `.pvActionMenu` on a
// button is for a trigger that `PVMenuButton` does not draw.
//
// Right-click: `.pvRightClickMenu` adds the menu's state, the right-click
// trigger and one VoiceOver action per enabled item on top of `.pvActionMenu`.
// `PVSelect` and the toolbar's history menu use `.pvContextMenu` directly: `PVSelect`'s open menu feeds its keys to `PVSelectSession` through `onKey`, and the history menu's rows are not action items.
// An AppKit host that owns its mouse (the Evidence graph canvas, whose document view takes every click) reports the
// click itself and presents `.pvActionMenu` over its own open state, in the coordinates of the view it is attached to.
// A native list is the exception: `pvNativeListBehavior`'s `menu` takes the same `PVActionMenuItem` sections and the
// platform's own context menu presents them, so a list row has no `.pvRightClickMenu`.

/// One row of an action menu.
struct PVActionMenuItem {
    let title: LocalizedStringResource
    var isEnabled: Bool = true
    var accessibilityIdentifier: String? = nil
    var action: () -> Void = {}

    /// The keyboard of an action menu that just opened: every title in order
    /// (disabled rows keep their slot so indexes match positions) and which
    /// rows are disabled, or nil when no item is enabled.
    static func keyboard(_ items: [PVActionMenuItem]) -> PVContextMenuKeyboard? {
        guard items.contains(where: \.isEnabled) else { return nil }
        return .opened(
            titles: items.map { L10n.string($0.title) },
            disabledRows: IndexSet(items.indices.filter { !items[$0].isEnabled })
        )
    }

    /// The keyboard for `items` when their rows change while the menu is open: `current`'s highlight
    /// stays when it is in range of the new rows and not on a disabled one, else nothing is highlighted.
    static func keyboard(_ items: [PVActionMenuItem], keeping current: PVContextMenuKeyboard?) -> PVContextMenuKeyboard? {
        guard var next = keyboard(items) else { return nil }
        if let index = current?.activeIndex, next.itemTitles.indices.contains(index), !next.disabledRows.contains(index) {
            next.activeIndex = index
        }
        return next
    }
}

/// The rows of an action menu; place inside `PVContextMenuPanel`.
struct PVActionMenuRows: View {
    let items: [PVActionMenuItem]

    var body: some View {
        ForEach(Array(items.enumerated()), id: \.offset) { i, item in
            PVContextMenuItem(
                item.title,
                index: item.isEnabled ? i : nil,
                isEnabled: item.isEnabled,
                accessibilityIdentifier: item.accessibilityIdentifier,
                action: item.action
            )
        }
    }
}

extension View {
    /// A right-click (or Ctrl-click) action menu on this view: opens at the
    /// pointer, has ↑/↓/⏎ navigation, and lists each enabled item as a
    /// VoiceOver action. The trigger and panel share this view's coordinates.
    func pvRightClickMenu(
        title: LocalizedStringResource? = nil,
        accessibilityIdentifier: String?,
        items: [PVActionMenuItem]
    ) -> some View {
        modifier(PVRightClickMenuModifier(
            heading: title.map { Text($0) },
            accessibilityIdentifier: accessibilityIdentifier,
            items: items
        ))
    }
}

private struct PVRightClickMenuModifier: ViewModifier {
    let heading: Text?
    let accessibilityIdentifier: String?
    let items: [PVActionMenuItem]

    @State private var menu = PVContextMenuState()

    func body(content: Content) -> some View {
        content
            .accessibilityActions {
                ForEach(Array(items.enumerated()).filter { $0.element.isEnabled }, id: \.offset) { _, item in
                    Button(action: item.action) { Text(item.title) }
                }
            }
            .pvContextMenuTrigger($menu)
            .pvActionMenu(
                $menu, heading: heading, accessibilityIdentifier: accessibilityIdentifier, items: items
            )
    }
}

/// Holds an action menu's keyboard, seeds it each time the menu opens or moves to a new origin, and
/// re-seeds it when the rows change while the menu is open (a row whose title or enabled state
/// changes stays reachable).
private struct PVActionMenuModifier: ViewModifier {
    @Binding var state: PVContextMenuState
    let heading: Text?
    let accessibilityIdentifier: String?
    let items: [PVActionMenuItem]
    let width: CGFloat

    @State private var keyboard = PVContextMenuKeyboard.inactive

    func body(content: Content) -> some View {
        content
            .onChange(of: state.isPresented) { _, open in
                if open { keyboard = PVActionMenuItem.keyboard(items) ?? .inactive }
            }
            // A new origin while open is a new menu (a right-click on another row moves it there
            // without closing): it starts with nothing highlighted, as a fresh open does.
            .onChange(of: state.origin) { _, _ in
                if state.isPresented { keyboard = PVActionMenuItem.keyboard(items) ?? .inactive }
            }
            .onChange(of: PVActionMenuItem.keyboard(items)) { _, _ in
                if state.isPresented { keyboard = PVActionMenuItem.keyboard(items, keeping: keyboard) ?? .inactive }
            }
            // A menu with no enabled item gets no keyboard: only Escape is taken.
            .pvContextMenu($state, keyboard: items.contains(where: \.isEnabled) ? $keyboard : nil) {
                PVContextMenuPanel(heading: heading, width: width, accessibilityIdentifier: accessibilityIdentifier) {
                    PVActionMenuRows(items: items)
                }
            }
    }
}

extension View {
    /// The one action-menu recipe: `state`'s menu on this view, listing `items`,
    /// with ↑/↓, Home/End, type-select and Return that skip disabled rows.
    /// The menu opens at `state.origin`, in this view's coordinates; the trigger
    /// (a button, or `.pvContextMenuTrigger`) sets it.
    func pvActionMenu(
        _ state: Binding<PVContextMenuState>,
        heading: Text? = nil,
        width: CGFloat = PVContextMenuPanel<EmptyView>.defaultWidth,
        accessibilityIdentifier: String?,
        items: [PVActionMenuItem]
    ) -> some View {
        modifier(PVActionMenuModifier(
            state: state, heading: heading, accessibilityIdentifier: accessibilityIdentifier, items: items, width: width
        ))
    }
}
