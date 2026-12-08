import AppKit

/// What the researcher pressed in a canvas control: Return or Escape. Tab is not
/// here; it follows AppKit's key view loop. Every canvas control reports these two.
enum GraphCanvasControlCommand: Equatable {
    case submit
    case cancel

    /// The command for a field editor selector; nil for every other one.
    init?(selector: Selector) {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)): self = .submit
        case #selector(NSResponder.cancelOperation(_:)): self = .cancel
        default: return nil
        }
    }
}

/// Whether a canvas control has focus and is enabled.
struct GraphCanvasControlState: Equatable {
    var isFocused = false
    var isEnabled = true

    /// The ring shows only on a focused, enabled control.
    var showsRing: Bool { isFocused && isEnabled }
}
