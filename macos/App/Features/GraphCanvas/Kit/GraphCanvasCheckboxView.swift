import AppKit

/// A checkbox for the canvas: a small box and its label, in the look the host passes
/// (``GraphCanvasCheckboxStyle``).
///
/// A click anywhere on it flips it on release inside, and never takes focus. It takes Tab
/// whenever it is enabled and shows the ring, and a bare Space flips it; Return and Escape are
/// reported as ``GraphCanvasControlCommand`` and change nothing. VoiceOver reads the label as
/// passed, the value 0 or 1, and the help.
final class GraphCanvasCheckboxView: NSView {
    let layout: GraphCanvasCheckboxLayout
    private let label: String
    private let help: String?
    private let style: GraphCanvasCheckboxStyle

    private(set) var state: GraphCanvasCheckboxState
    /// A mouse press began on the checkbox and its release has not come.
    private var pressBegan = false

    /// The user flipped it: the new value. Not called when code sets ``isOn``.
    var onChange: ((Bool) -> Void)?
    /// Return (`submit`) or Escape (`cancel`) while focused.
    var onCommand: ((GraphCanvasControlCommand) -> Void)?

    init(isOn: Bool, label: String, style: GraphCanvasCheckboxStyle = .standard, accessibilityHelp: String? = nil) {
        self.label = label
        self.style = style
        help = accessibilityHelp
        layout = GraphCanvasCheckboxLayout(label: label, style: style)
        state = GraphCanvasCheckboxState(isOn: isOn)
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

    /// Always takes Tab while enabled, whatever the keyboard navigation setting says. A mouse press
    /// does not make it first responder (the window asks before it sends the press), so a click
    /// leaves the cursor where it was.
    override var acceptsFirstResponder: Bool {
        state.control.isEnabled && NSApp.currentEvent?.type != .leftMouseDown
    }
    override var canBecomeKeyView: Bool { state.control.isEnabled }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func becomeFirstResponder() -> Bool {
        guard state.control.isEnabled else { return false }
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

    /// The click flips when the press began here and the release is inside the checkbox.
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

    /// Typed text means nothing to a checkbox, and does not beep.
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
        if state.isOn {
            painter.fillRound(layout.box, radius: style.cornerRadius, style.checkedFill.opacity(opacity))
            let side = style.checkSize
            painter.symbol(
                PVSymbol.check,
                in: CGRect(x: layout.box.midX - side / 2, y: layout.box.midY - side / 2, width: side, height: side),
                style.checkColor.opacity(opacity)
            )
        } else {
            painter.strokeRound(
                layout.box.insetBy(dx: 0.5, dy: 0.5), radius: style.cornerRadius, style.edge.opacity(opacity), width: 1
            )
        }
        painter.text(
            label, in: layout.labelRect, font: style.labelFont, color: style.labelColor.opacity(opacity),
            lines: 1, kern: style.labelKern, uppercased: style.labelUppercased
        )
        if state.control.showsRing { layout.ring.paint(painter) }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    // MARK: Accessibility

    override func accessibilityRole() -> NSAccessibility.Role? { .checkBox }
    override func accessibilityLabel() -> String? { label }
    override func accessibilityHelp() -> String? { help }
    override func accessibilityValue() -> Any? { NSNumber(value: state.isOn ? 1 : 0) }
    override func isAccessibilityEnabled() -> Bool { state.control.isEnabled }

    override func accessibilityPerformPress() -> Bool {
        guard state.control.isEnabled else { return false }
        userFlip()
        return true
    }
}
