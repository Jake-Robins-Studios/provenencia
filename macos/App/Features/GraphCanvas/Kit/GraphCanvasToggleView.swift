import AppKit

/// An on/off switch for the canvas, painted here in the design system switch's size and look
/// until the card draws its own.
///
/// A click flips it on release inside, and never takes focus. With keyboard navigation on (``GraphCanvasLiveContentView/keyboardNavigation``)
/// it takes Tab and shows the ring, and a bare Space flips it; Return and Escape are reported as
/// ``GraphCanvasControlCommand`` and change nothing. Give each toggle an `accessibilityLabel`.
final class GraphCanvasToggleView: NSView {
    let layout = GraphCanvasToggleLayout()
    private let label: String

    private(set) var state: GraphCanvasToggleState
    /// A mouse press began on the toggle and its release has not come.
    private var pressBegan = false

    /// The user flipped it: the new value. Not called when code sets ``isOn``.
    var onChange: ((Bool) -> Void)?
    /// Return (`submit`) or Escape (`cancel`) while focused.
    var onCommand: ((GraphCanvasControlCommand) -> Void)?

    init(isOn: Bool, accessibilityLabel: String) {
        label = accessibilityLabel
        state = GraphCanvasToggleState(isOn: isOn)
        super.init(frame: CGRect(origin: .zero, size: layout.size))
        setAccessibilityElement(true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var intrinsicContentSize: NSSize { layout.size }

    /// The value. Setting it from code is silent.
    var isOn: Bool {
        get { state.isOn }
        set {
            guard newValue != state.isOn else { return }
            state.isOn = newValue
            needsDisplay = true
        }
    }

    var isEnabled: Bool {
        get { state.control.isEnabled }
        set {
            guard newValue != state.control.isEnabled else { return }
            state.control.isEnabled = newValue
            if !newValue, state.control.isFocused { window?.makeFirstResponder(nil) }
            needsDisplay = true
        }
    }

    // MARK: Focus

    /// The kit's one reading of the keyboard navigation setting: the nearest live content view's.
    /// A toggle outside one takes no focus.
    private var keyboardNavigation: Bool {
        var view = superview
        while let current = view {
            if let live = current as? GraphCanvasLiveContentView { return live.keyboardNavigation() }
            view = current.superview
        }
        return false
    }

    private var takesFocus: Bool { state.control.isEnabled && keyboardNavigation }

    override var acceptsFirstResponder: Bool { takesFocus }
    override var canBecomeKeyView: Bool { takesFocus }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func becomeFirstResponder() -> Bool {
        guard takesFocus else { return false }
        state.control.isFocused = true
        needsDisplay = true
        return true
    }

    override func resignFirstResponder() -> Bool {
        state.control.isFocused = false
        needsDisplay = true
        return true
    }

    // MARK: Input

    private func userFlip() {
        guard state.flip() else { return }
        needsDisplay = true
        NSAccessibility.post(element: self, notification: .valueChanged)
        onChange?(state.isOn)
    }

    /// A press starts a click; it takes no focus and flips nothing until the release.
    override func mouseDown(with event: NSEvent) {
        pressBegan = state.control.isEnabled
    }

    /// The click flips when the press began here and the release is inside the toggle.
    override func mouseUp(with event: NSEvent) {
        defer { pressBegan = false }
        guard pressBegan, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        userFlip()
    }

    override func keyDown(with event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if event.characters == " ", modifiers.isEmpty {
            // A held Space repeats; only the first press flips.
            if !event.isARepeat { userFlip() }
        } else {
            interpretKeyEvents([event])
        }
    }

    /// Typed text means nothing to a toggle, and does not beep.
    override func insertText(_ insertString: Any) {}

    /// Return and Escape are commands; Tab and Shift-Tab follow the key view loop; the rest are ignored.
    override func doCommand(by selector: Selector) {
        if let command = GraphCanvasControlCommand(selector: selector) {
            onCommand?(command)
        } else if selector == #selector(NSResponder.insertTab(_:)) {
            window?.selectNextKeyView(nil)
        } else if selector == #selector(NSResponder.insertBacktab(_:)) {
            window?.selectPreviousKeyView(nil)
        }
    }

    // MARK: Painting

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        let opacity = state.control.isEnabled ? 1.0 : 0.5
        painter.fillRound(
            layout.track, radius: layout.track.height / 2,
            (state.isOn ? PVColor.accent : PVSwitch.trackOff).opacity(opacity)
        )
        let thumb = layout.thumb(isOn: state.isOn)
        painter.fillRound(thumb, radius: thumb.height / 2, PVPalette.paper0.opacity(opacity))
        if state.control.showsRing { layout.ring.paint(painter) }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    // MARK: Accessibility

    override func accessibilityRole() -> NSAccessibility.Role? { .checkBox }
    override func accessibilitySubrole() -> NSAccessibility.Subrole? { .switch }
    override func accessibilityLabel() -> String? { label }
    override func accessibilityValue() -> Any? { NSNumber(value: state.isOn ? 1 : 0) }
    override func isAccessibilityEnabled() -> Bool { state.control.isEnabled }

    override func accessibilityPerformPress() -> Bool {
        guard state.control.isEnabled else { return false }
        userFlip()
        return true
    }
}
