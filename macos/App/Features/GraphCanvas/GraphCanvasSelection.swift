import Foundation

/// The cards a host has selected, and the one opened for its inner controls.
/// Pure and over string ids, so a second host (a family tree) shares it. What
/// Return or Space does, snapping and persistence stay with the host.
struct GraphCanvasSelection: Equatable {
    /// Selected cards. A click holds one; a rectangle holds several.
    private(set) var ids: Set<String> = []
    /// The card opened for its inner controls: "inside" it. Return on a focused card sets it, and
    /// Tab then visits the card's parts (``GraphCanvasFocus``). Cleared whenever it leaves `ids`.
    private(set) var activated: String?

    /// The only selected card, or nil when none or several are selected.
    var single: String? {
        ids.count == 1 ? ids.first : nil
    }

    /// Selects one card, or empties the selection. Clears an activation that is another card's.
    mutating func select(_ id: String?) {
        ids = id.map { [$0] } ?? []
        if activated != id {
            activated = nil
        }
    }

    /// Replaces the selection with those of `ids` that are in `cards`.
    mutating func replace(_ ids: Set<String>, within cards: Set<String>) {
        self.ids = ids.intersection(cards)
        if let activated, !self.ids.contains(activated) {
            self.activated = nil
        }
    }

    /// Shift-click: adds a card to the selection, or removes it.
    mutating func toggle(_ id: String, within cards: Set<String>) {
        var next = ids
        if next.contains(id) {
            next.remove(id)
        } else {
            next.insert(id)
        }
        replace(next, within: cards)
    }

    /// A rectangle was released: replaces the selection with its cards, or adds them.
    mutating func finishMarquee(_ ids: Set<String>, additive: Bool, within cards: Set<String>) {
        replace(additive ? self.ids.union(ids) : ids, within: cards)
    }

    /// Selects one card and opens it for its inner controls.
    mutating func activate(_ id: String) {
        ids = [id]
        activated = id
    }

    mutating func deactivate() {
        activated = nil
    }

    /// A card left the graph.
    mutating func remove(_ id: String) {
        ids.remove(id)
        if activated == id {
            activated = nil
        }
    }

    /// The cards a drag from `anchor` moves: the anchor first, then the other selected
    /// cards in `order`, when the anchor is a selected card. Otherwise the anchor alone
    /// becomes the selection.
    mutating func dragSet(anchor: String, order: [String]) -> [String] {
        if order.contains(anchor), ids.contains(anchor) {
            return [anchor] + order.filter { $0 != anchor && ids.contains($0) }
        }
        select(anchor)
        return [anchor]
    }
}
