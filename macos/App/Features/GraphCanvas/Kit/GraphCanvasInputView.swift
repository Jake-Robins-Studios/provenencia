import AppKit
import SwiftUI

/// A single-line text input for the canvas: chrome and focus ring painted by
/// this view, text edited by an `NSTextField`, so the field editor brings IME,
/// undo and VoiceOver.
///
/// It claims Return and Escape only (``GraphCanvasControlCommand``); Tab follows
/// AppKit's key view loop. Its look is the design system's input look, or a flat line
/// (``GraphCanvasInputStyle``) for a card that draws the focus mark itself. Give each input an `accessibilityLabel`.
final class GraphCanvasInputView: NSView, NSTextFieldDelegate {
    let layout: GraphCanvasInputLayout
    private let field = GraphCanvasInputTextField()
    private let placeholder: String

    /// Focus and enabled, which decide the ring and the border.
    private(set) var state = GraphCanvasControlState()

    /// Called for Return and Escape.
    var onCommand: ((GraphCanvasControlCommand) -> Void)?
    /// Called with the whole text after each edit.
    var onTextChange: ((String) -> Void)?
    /// Asked for every other selector after ``onCommand``'s two (arrows, Home, Page keys);
    /// true means the host took it, false hands it to the field editor.
    var onOtherCommand: ((Selector) -> Bool)?
    /// Called with true when the field takes focus and false when it loses it.
    var onFocusChange: ((Bool) -> Void)?

    init(
        layout: GraphCanvasInputLayout,
        font: NSFont,
        text: String,
        placeholder: String,
        accessibilityLabel: String
    ) {
        self.layout = layout
        self.placeholder = placeholder
        super.init(frame: CGRect(origin: .zero, size: layout.size))
        field.frame = layout.text
        field.font = font
        field.stringValue = text
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.cell?.lineBreakMode = .byClipping
        field.delegate = self
        field.onFocusChange = { [weak self] focused in self?.setFocused(focused) }
        field.setAccessibilityLabel(accessibilityLabel)
        addSubview(field)
        applyColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var intrinsicContentSize: NSSize { layout.size }

    /// The text field: the view that takes focus and Tab.
    var keyView: NSView { field }

    var text: String {
        get { field.stringValue }
        set { field.stringValue = newValue }
    }

    /// The text's color while enabled; the design system's primary text unless the host sets one.
    var textColor: Color = PVColor.textPrimary {
        didSet { applyColors() }
    }

    var isEnabled: Bool {
        get { state.isEnabled }
        set {
            guard newValue != state.isEnabled else { return }
            state.isEnabled = newValue
            field.isEnabled = newValue
            if !newValue, state.isFocused { window?.makeFirstResponder(nil) }
            applyColors()
            needsDisplay = true
        }
    }

    private func setFocused(_ focused: Bool) {
        guard state.isFocused != focused else { return }
        state.isFocused = focused
        needsDisplay = true
        onFocusChange?(focused)
    }

    /// A press on the padding focuses the field.
    override func mouseDown(with event: NSEvent) {
        guard state.isEnabled else { return }
        window?.makeFirstResponder(field)
    }

    override func draw(_ dirtyRect: NSRect) {
        let painter = PVPainter()
        if layout.style == .label {
            if state.showsRing { layout.ring.paint(painter) }
            return
        }
        guard layout.style == .boxed else {
            let color = PVInputChrome.borderColor(focused: state.isFocused, invalid: false)
            painter.fill(CGRect(x: 0, y: layout.chrome.maxY - 1, width: layout.chrome.width, height: 1), color)
            return
        }
        painter.fillRound(layout.chrome, radius: PVRadius.sm, PVColor.surfaceRaised)
        painter.strokeRound(
            layout.chrome.insetBy(dx: 0.5, dy: 0.5),
            radius: PVRadius.sm,
            PVInputChrome.borderColor(focused: state.isFocused, invalid: false),
            width: 1
        )
        if state.showsRing, layout.paintsRing { layout.ring.paint(painter) }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
        needsDisplay = true
    }

    /// Resolves the text and placeholder colors for the current appearance.
    private func applyColors() {
        let appearance = effectiveAppearance
        field.textColor = PVPainter.color(state.isEnabled ? textColor : PVColor.textFaint, in: appearance)
        field.placeholderAttributedString = NSAttributedString(
            string: placeholder,
            attributes: [
                .foregroundColor: PVPainter.color(PVColor.textMuted, in: appearance),
                .font: field.font ?? NSFont.systemFont(ofSize: NSFont.systemFontSize),
            ]
        )
    }

    // MARK: NSTextFieldDelegate

    func controlTextDidChange(_ notification: Notification) {
        onTextChange?(field.stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        guard let command = GraphCanvasControlCommand(selector: commandSelector) else {
            return onOtherCommand?(commandSelector) ?? false
        }
        onCommand?(command)
        return true
    }
}

/// Reports focus: `becomeFirstResponder` for taking it, `textDidEndEditing` for
/// losing it (the field editor, not the field, is first responder while editing).
private final class GraphCanvasInputTextField: NSTextField {
    var onFocusChange: ((Bool) -> Void)?

    override var acceptsFirstResponder: Bool { isEnabled && super.acceptsFirstResponder }

    /// The input paints its own focus mark (a line or a ring), never AppKit's rounded outline.
    override var focusRingType: NSFocusRingType {
        get { .none }
        set {}
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        // The AppKit twin of `pvNoSystemSuggestions()`: the system's AutoFill panel showed up empty
        // under an open row the first time a field took focus after launch, and a catalog value is
        // not a contact or a word to correct.
        contentType = nil
        isAutomaticTextCompletionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        // The field editor takes the focus and would draw AppKit's rounded ring round the field. The
        // window's shared field editor keeps this setting for the other fields in the window. It also
        // corrects, completes and predicts as the researcher types, which a catalog value does not want.
        if let editor = currentEditor() as? NSTextView {
            editor.focusRingType = .none
            editor.isAutomaticSpellingCorrectionEnabled = false
            editor.isAutomaticTextReplacementEnabled = false
            editor.isAutomaticTextCompletionEnabled = false
            editor.inlinePredictionType = .no
        }
        if accepted { onFocusChange?(true) }
        return accepted
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        // Tab on a one-stop loop hands focus straight back to this field.
        onFocusChange?(currentEditor() != nil)
    }
}
