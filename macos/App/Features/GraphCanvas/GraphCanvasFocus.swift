import CoreGraphics

/// Where the keyboard is on a canvas: the focused item (a card) and, inside the item opened for
/// its inner controls, the focused part. Not the selection: the selection is what an action acts
/// on, the focus is where Tab, Return and Space go.
///
/// Pure and over string ids, so a second host shares it. It keeps the last index of the item and
/// part beside their ids, and `resolved` reads against the order, parts and opened item as they are
/// now: an id that has gone gives the one now at its kept index, clamped. Nothing has to hook a
/// delete or a rule load to keep it right.
struct GraphCanvasFocus: Equatable {
    enum Step: Equatable { case next, previous }

    /// A card as the order sees it: its id and its top-leading corner in grid space.
    struct Item: Equatable {
        var id: String
        var origin: CGPoint
    }

    /// The focus read against the current items.
    struct Resolved: Equatable {
        var item: String?
        var part: String?
    }

    private(set) var itemID: String?
    private var itemIndex = 0
    private var partID: String?
    private var partIndex = 0

    /// The ids in Tab order: top first, then left, then id, so the order is total.
    static func order(_ items: [Item]) -> [String] {
        items.sorted {
            if $0.origin.y != $1.origin.y { return $0.origin.y < $1.origin.y }
            if $0.origin.x != $1.origin.x { return $0.origin.x < $1.origin.x }
            return $0.id < $1.id
        }.map(\.id)
    }

    /// The focus now. The item is the focused one, else the one now at its index, else nil (also with
    /// no focus at all). A part exists only when `activated` is that item: the focused one, else the
    /// one now at its index.
    func resolved(order: [String], parts: (String) -> [String], activated: String?) -> Resolved {
        guard let item = resolvedItem(order: order) else { return Resolved(item: nil, part: nil) }
        guard activated == item else { return Resolved(item: item, part: nil) }
        return Resolved(item: item, part: resolvedPart(in: parts(item)))
    }

    /// Moves the focus one stop: within the parts of the opened focused item, wrapping, else among
    /// the items (with no focus, `.next` lands on the first and `.previous` on the last). Past the
    /// last item going `.next`, or before the first going `.previous`, the focus is cleared and this
    /// returns false: Tab leaves the items, as in any Mac view. Also false when there is nothing to
    /// visit.
    mutating func step(_ step: Step, order: [String], parts: (String) -> [String], activated: String?) -> Bool {
        let now = resolved(order: order, parts: parts, activated: activated)
        if let item = now.item, let part = now.part {
            let stops = parts(item)
            guard let index = stops.firstIndex(of: part) else { return false }
            let next = Self.wrapped(index, step, count: stops.count)
            keep(item: item, order: order)
            partID = stops[next]
            partIndex = next
            return true
        }
        guard !order.isEmpty else { return false }
        let target: Int
        if let item = now.item, let index = order.firstIndex(of: item) {
            let next = step == .next ? index + 1 : index - 1
            guard order.indices.contains(next) else {
                self = GraphCanvasFocus()
                return false
            }
            target = next
        } else {
            target = step == .next ? 0 : order.count - 1
        }
        itemID = order[target]
        itemIndex = target
        resetPart()
        return true
    }

    /// The keys arrived from another view: focuses the first item (`.next`) or the last
    /// (`.previous`) when nothing is focused. A focus the canvas already holds stays.
    mutating func arrive(_ step: Step, order: [String]) {
        guard itemID == nil, !order.isEmpty else { return }
        let target = step == .next ? 0 : order.count - 1
        itemID = order[target]
        itemIndex = target
        resetPart()
    }

    /// A pick moved to `id`: the focus follows it when there is one. The same item keeps its part.
    mutating func follow(_ id: String, order: [String]) {
        guard itemID != nil, let index = order.firstIndex(of: id) else { return }
        if resolvedItem(order: order) == id {
            itemID = id
            itemIndex = index
            return
        }
        itemID = id
        itemIndex = index
        resetPart()
    }

    /// Pins the focus to the item now resolved when its own has gone, so the change is seen once.
    /// Returns true when the focused item changed.
    mutating func settle(order: [String]) -> Bool {
        guard let itemID, let now = resolvedItem(order: order), now != itemID,
              let index = order.firstIndex(of: now)
        else { return false }
        self.itemID = now
        itemIndex = index
        return true
    }

    /// Entering the item: the first part.
    mutating func resetPart() {
        partID = nil
        partIndex = 0
    }

    // MARK: Resolving

    private func resolvedItem(order: [String]) -> String? {
        guard let itemID, !order.isEmpty else { return nil }
        if order.contains(itemID) { return itemID }
        return order[min(itemIndex, order.count - 1)]
    }

    private func resolvedPart(in stops: [String]) -> String? {
        guard !stops.isEmpty else { return nil }
        if let partID, stops.contains(partID) { return partID }
        return stops[min(partIndex, stops.count - 1)]
    }

    /// Stores the resolved item and its index, so a later read starts from where this one stood.
    private mutating func keep(item: String, order: [String]) {
        guard let index = order.firstIndex(of: item) else { return }
        itemID = item
        itemIndex = index
    }

    private static func wrapped(_ index: Int, _ step: Step, count: Int) -> Int {
        switch step {
        case .next: (index + 1) % count
        case .previous: (index + count - 1) % count
        }
    }
}
