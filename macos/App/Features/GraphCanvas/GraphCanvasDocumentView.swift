@preconcurrency import AppKit
import SwiftUI

/// Scroll document that owns canvas mouse sequences and hosts paint-only SwiftUI.
///
/// Hit-testing returns this view, so nested `NSHostingView`s never steal pointer
/// events, except over a live control: a live item's own controls
/// (``GraphCanvasItemLayer/live``) take their own clicks. Empty-canvas drag pans
/// via ``GraphCanvasPointerController``.
///
/// Two layers of content: the host's base SwiftUI view (grid, edges, overlays)
/// at the bottom, and ``items`` — one view per item — above it. An item
/// drag moves its item view directly; no SwiftUI runs per pointer event.
final class GraphCanvasDocumentView: NSView {
    let pointer: GraphCanvasPointerController
    private(set) lazy var items = GraphCanvasItemLayer(container: self)
    /// The grid point this view's top-left stands on. Hosts speak grid space;
    /// this view converts at the edge: mouse events to grid points, and item
    /// origins to document frames. The scroll view sets it.
    var contentOrigin: CGPoint = .zero {
        didSet {
            guard contentOrigin != oldValue else { return }
            items.placeAll()
        }
    }
    private var hostingView: NSHostingView<AnyView>?
    private var trackingArea: NSTrackingArea?
    // `deinit` removes these, so they cannot be main-actor isolated.
    nonisolated(unsafe) private var flagsMonitor: Any?
    nonisolated(unsafe) private var resignKeyObserver: Any?

    override var isFlipped: Bool { true }

    /// The canvas is a key view: its keys reach it as first responder, so a live
    /// control that holds the cursor gets its own keys first.
    /// A press on the live item leaves the cursor with its control; every other press, and Tab, may
    /// take it (`mouseDown`'s own `makeFirstResponder` for a canvas click relies on that).
    override var acceptsFirstResponder: Bool {
        guard let event = NSApp.currentEvent, event.type == .leftMouseDown else { return true }
        return !isOnLiveItem(gridPoint(for: event))
    }

    /// The host's answer to a key: true when it used it. Unused keys go up the responder chain.
    var onKey: (GraphCanvasKey) -> Bool = { _ in false }

    /// Whether the keyboard moves among the items: the system's Keyboard navigation setting. Read
    /// once here; off, Tab follows the key view loop as it always did and no arrival is reported.
    var keyboardNavigation: () -> Bool = { NSApp.isFullKeyboardAccessEnabled }

    /// The canvas took or gave up the keys, so a host can show its focus only while it has them.
    var onKeysChanged: (GraphCanvasKeysChange) -> Void = { _ in }

    init(pointer: GraphCanvasPointerController, frame: NSRect) {
        self.pointer = pointer
        super.init(frame: frame)
        wantsLayer = true
        pointer.stackIndex = { [weak self] in self?.items.stackIndex(of: $0) }
        items.contentOrigin = { [weak self] in self?.contentOrigin ?? .zero }
        items.onLiveLeft = { [weak self] in self?.takeKeysIfNobodyHas() }
        items.onItemAction = { [weak self] in self?.pointer.onItemAction?($0, $1) }
        pointer.onHitTargetsChanged = { [weak self] in self?.items.hitTargetsChanged($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func installHostingRoot(_ root: AnyView) {
        if let hostingView {
            hostingView.rootView = root
            hostingView.frame = bounds
            return
        }
        let hosting = NSHostingView(rootView: root)
        hosting.frame = bounds
        hosting.autoresizingMask = [.width, .height]
        addSubview(hosting, positioned: .below, relativeTo: nil)
        hostingView = hosting
    }

    /// The grid point under a point in this view's own coordinates.
    func gridPoint(forDocumentPoint point: CGPoint) -> CGPoint {
        GraphCanvasCoordinates.gridPoint(point, origin: contentOrigin)
    }

    private func gridPoint(for event: NSEvent) -> CGPoint {
        gridPoint(forDocumentPoint: convert(event.locationInWindow, from: nil))
    }

    func resizeDocument(to size: CGSize) {
        setFrameSize(size)
        hostingView?.frame = bounds
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateTrackingAreas()
        if window != nil {
            installShiftTracking()
            takeKeysIfNobodyHas()
        } else {
            removeShiftTracking()
        }
    }

    deinit {
        if let flagsMonitor { NSEvent.removeMonitor(flagsMonitor) }
        if let resignKeyObserver { NotificationCenter.default.removeObserver(resignKeyObserver) }
    }

    /// Shift as the canvas should see it: not while a text field is being edited.
    nonisolated static func reportedShift(_ flags: NSEvent.ModifierFlags, textHasFocus: Bool) -> Bool {
        !textHasFocus && flags.contains(.shift)
    }

    /// A text field usually holds first responder while Shift matters, so a local
    /// monitor sees the modifier keys rather than `flagsChanged` on this view.
    private func installShiftTracking() {
        removeShiftTracking()
        pointer.setShiftHeld(
            Self.reportedShift(NSEvent.modifierFlags, textHasFocus: window?.firstResponder is NSText)
        )
        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, event.window === self.window else { return }
                self.pointer.setShiftHeld(
                    Self.reportedShift(
                        event.modifierFlags,
                        textHasFocus: self.window?.firstResponder is NSText
                    )
                )
            }
            return event
        }
        resignKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointer.setShiftHeld(false) }
        }
    }

    private func removeShiftTracking() {
        if let flagsMonitor { NSEvent.removeMonitor(flagsMonitor) }
        if let resignKeyObserver { NotificationCenter.default.removeObserver(resignKeyObserver) }
        flagsMonitor = nil
        resignKeyObserver = nil
        pointer.setShiftHeld(false)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let options: NSTrackingArea.Options = [
            .activeInKeyWindow,
            .mouseMoved,
            .mouseEnteredAndExited,
            .inVisibleRect,
        ]
        let area = NSTrackingArea(rect: .zero, options: options, owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    /// This view, or the live control under `point` (given in the superview's
    /// coordinates, like every `hitTest`).
    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = superview.map { convert(point, from: $0) } ?? point
        guard bounds.contains(local) else { return nil }
        return items.liveHitView(atDocumentPoint: local) ?? self
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// A right-click: reported to the host with the item and action under it.
    override func rightMouseDown(with event: NSEvent) {
        reportSecondaryClick(event)
    }

    /// Reports a secondary click, with the point in the enclosing scroll view's top-left space.
    /// No scroll view, no report.
    private func reportSecondaryClick(_ event: NSEvent) {
        guard let scroll = enclosingScrollView else { return }
        let viewPoint = GraphCanvasCoordinates.topLeftPoint(
            scroll.convert(event.locationInWindow, from: nil),
            in: scroll.bounds.size,
            flipped: scroll.isFlipped
        )
        pointer.secondaryClick(gridPoint: gridPoint(for: event), viewPoint: viewPoint)
    }

    override func mouseDown(with event: NSEvent) {
        // A Control-click is a right-click: it reports and goes no further, so it never selects,
        // presses or takes the keys.
        if PVRightClickCatcherView.isContextClick(event) {
            reportSecondaryClick(event)
            return
        }
        let grid = gridPoint(for: event)
        // A click that reaches this view is canvas intent (a live control took its own click),
        // except on the live item itself: its control keeps the cursor while the item is selected
        // or dragged.
        if !isOnLiveItem(grid) { window?.makeFirstResponder(self) }
        let shiftDown = event.modifierFlags.contains(.shift)
        pointer.setShiftHeld(shiftDown)
        pointer.mouseDown(
            gridPoint: grid,
            windowPoint: event.locationInWindow,
            shiftDown: shiftDown,
            clickCount: event.clickCount
        )
    }

    override func mouseDragged(with event: NSEvent) {
        pointer.mouseDragged(gridPoint: gridPoint(for: event), windowPoint: event.locationInWindow)
        items.applyDragOffsets(pointer.offsets)
    }

    override func mouseUp(with event: NSEvent) {
        pointer.mouseUp(gridPoint: gridPoint(for: event), windowPoint: event.locationInWindow)
        // The dropped item returns to its pushed origin; the host's drop
        // handler pushes the new origin in the same update.
        items.applyDragOffsets(pointer.offsets)
    }

    override func mouseMoved(with event: NSEvent) {
        pointer.mouseMoved(gridPoint: gridPoint(for: event))
        syncToolTip()
    }

    override func mouseEntered(with event: NSEvent) {
        pointer.mouseEntered()
    }

    override func mouseExited(with event: NSEvent) {
        pointer.mouseExited()
        syncToolTip()
    }

    /// The view owns the mouse (`hitTest` returns self except over a live
    /// control), so the hovered action's help is this view's tool tip; set only
    /// when it changes.
    private func syncToolTip() {
        let help = pointer.hoveredHelp
        if toolTip != help { toolTip = help }
    }

    // MARK: - Keys

    /// Whether the topmost item at `grid` is the live one.
    private func isOnLiveItem(_ grid: CGPoint) -> Bool {
        guard let live = items.live else { return false }
        let hit = GraphCanvasPointerHitTesting.topmostTarget(
            at: grid, in: pointer.hitTargets, stackIndex: pointer.stackIndex
        )
        return hit?.id == live.id
    }

    /// Takes first responder when the window has none, so the canvas's keys work as it
    /// appears and after a live control that held the cursor has gone. Someone else's
    /// cursor (a field, the sidebar) is left where it is.
    func takeKeysIfNobodyHas() {
        guard let window else { return }
        let holder = window.firstResponder
        // Nobody holds it, or the view that hosts this canvas does (SwiftUI's own).
        let unheld = holder == nil || holder === window || (holder as? NSView).map { isDescendant(of: $0) } == true
        guard unheld else { return }
        window.makeFirstResponder(self)
    }

    /// The direction a ``takeKeys(arrival:)`` ask came from, held while it makes this view first
    /// responder, so the one report `becomeFirstResponder` makes carries it.
    private var requestedArrival: GraphCanvasFocus.Step?

    /// Takes the keys from whoever has them, as an arrival from `arrival` (Tab's direction). With
    /// the keys already here, reports the arrival itself, once.
    func takeKeys(arrival: GraphCanvasFocus.Step?) {
        guard let window else { return }
        if window.firstResponder === self {
            onKeysChanged(GraphCanvasKeysChange(arrival: arrival, navigation: keyboardNavigation()))
            return
        }
        requestedArrival = arrival
        defer { requestedArrival = nil }
        window.makeFirstResponder(self)
    }

    override func becomeFirstResponder() -> Bool {
        guard super.becomeFirstResponder() else { return false }
        if let requestedArrival {
            onKeysChanged(GraphCanvasKeysChange(arrival: requestedArrival, navigation: keyboardNavigation()))
        } else {
            onKeysChanged(GraphCanvasKeysChange(
                direction: window?.keyViewSelectionDirection ?? .directSelection, navigation: keyboardNavigation()
            ))
        }
        return true
    }

    override func resignFirstResponder() -> Bool {
        guard super.resignFirstResponder() else { return false }
        onKeysChanged(.lost)
        return true
    }

    private static let tabKeyCode: UInt16 = 48

    /// Control-Tab is the host's section move while keyboard navigation is on; unused (or with
    /// navigation off) it leaves for the window's next view whatever the canvas does with Tab.
    override func keyDown(with event: NSEvent) {
        if event.keyCode == Self.tabKeyCode, event.modifierFlags.contains(.control) {
            let backwards = event.modifierFlags.contains(.shift)
            if keyboardNavigation(), onKey(backwards ? .controlBackTab : .controlTab) { return }
            if backwards {
                window?.selectPreviousKeyView(self)
            } else {
                window?.selectNextKeyView(self)
            }
            return
        }
        interpretKeyEvents([event])
    }

    /// Return, Escape, the arrows and, with keyboard navigation on, Tab are commands; Space arrives
    /// as text. Anything the host does not use goes up the chain.
    override func doCommand(by selector: Selector) {
        if let key = GraphCanvasKey(selector: selector) {
            let isTab = key == .tab || key == .backTab
            if (!isTab || keyboardNavigation()), onKey(key) { return }
        }
        // `interpretKeyEvents` turns Tab into a command; with no use for it here it follows the key view loop, as the kit's checkbox does.
        switch selector {
        case #selector(NSResponder.insertTab(_:)): window?.selectNextKeyView(self)
        case #selector(NSResponder.insertBacktab(_:)): window?.selectPreviousKeyView(self)
        default: super.doCommand(by: selector)
        }
    }

    override func insertText(_ insertString: Any) {
        if (insertString as? String) == " ", onKey(.space) { return }
        super.insertText(insertString)
    }

    // MARK: - Accessibility

    /// A group named by the host, so VoiceOver can interact with the canvas
    /// and use its item rotors.
    override func isAccessibilityElement() -> Bool { true }

    override func accessibilityRole() -> NSAccessibility.Role? { .group }

    /// The part or card the canvas's focus ring is on, else the canvas: the system reads this when
    /// the canvas holds the keys.
    override var accessibilityFocusedUIElement: Any? {
        // AppKit calls this on the main thread; the override is nonisolated.
        MainActor.assumeIsolated { items.focusedAccessibilityElement ?? self as NSObject }
    }

    override func accessibilityCustomRotors() -> [NSAccessibilityCustomRotor] {
        rotorSearches = items.rotorNames.map { GraphCanvasRotorSearch(name: $0, layer: items) }
        return rotorSearches.map { NSAccessibilityCustomRotor(label: $0.name, itemSearchDelegate: $0) }
    }

    /// Rotors hold their search delegate weakly; keep the current ones alive.
    private var rotorSearches: [GraphCanvasRotorSearch] = []
}
