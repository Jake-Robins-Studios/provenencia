import AppKit

/// The controls a live canvas item hosts (``GraphCanvasItemLayer/live``).
///
/// It closes the key view loop over its ``stops`` so Tab and Shift-Tab cycle
/// them and never leave the card, and it lets a click on its background reach the
/// canvas pointer, so selecting and dragging a live card stay the pointer's.
class GraphCanvasLiveContentView: NSView {
    /// The views Tab visits, in order, supplied by the host: `nextKeyView` goes
    /// 0 → 1 → … → last → 0. AppKit applies the order; this view only closes the loop.
    var stops: [NSView] = [] {
        didSet {
            for old in oldValue where !stops.contains(where: { $0 === old }) { old.nextKeyView = nil }
            closeLoop()
        }
    }

    /// Whether keyboard navigation is on, which decides if a control that Tab skips by default
    /// (a toggle) takes focus: the system's Full Keyboard Access setting. The kit reads it here
    /// and nowhere else; a test sets it.
    var keyboardNavigation: () -> Bool = { NSApp.isFullKeyboardAccessEnabled }

    /// The visible area changed (a scroll, pan or zoom). The content is drawn at actual size
    /// while the canvas scales, so a host closes what floats off it; the default does nothing.
    /// `byReveal` is true when the host's own reveal moved the camera: what floats follows it
    /// instead of closing.
    func viewportChanged(byReveal: Bool) {}

    override var isFlipped: Bool { true }

    /// The control under the point, or nil: the view's own background is not a hit.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        return hit === self ? nil : hit
    }

    /// Makes `stops[index]` first responder; nothing out of range or without a window.
    func focus(stopAt index: Int) {
        guard stops.indices.contains(index), let window else { return }
        window.makeFirstResponder(stops[index])
    }

    private func closeLoop() {
        for (index, stop) in stops.enumerated() {
            stop.nextKeyView = stops[(index + 1) % stops.count]
        }
    }
}
