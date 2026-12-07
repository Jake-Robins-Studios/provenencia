import AppKit

/// What the researcher pressed in a canvas input: Return or Escape. Tab is not
/// here; it follows AppKit's key view loop.
enum GraphCanvasInputCommand: Equatable {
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

/// Whether a canvas input has focus and is enabled.
struct GraphCanvasInputState: Equatable {
    var isFocused = false
    var isEnabled = true

    /// The ring shows only on a focused, enabled input.
    var showsRing: Bool { isFocused && isEnabled }
}

/// Where a canvas input's chrome, text and ring sit, from its width and font.
///
/// The input view paints and places its text field from this, and tests read
/// it without a view. The ring sits in the margin around the chrome, so the
/// whole input is `size`.
struct GraphCanvasInputLayout: Equatable {
    static let paddingX = PVInputChrome.horizontalInset
    static let paddingY: CGFloat = 4
    /// The margin the ring paints in, around the chrome.
    static let ringMargin = PVElevation.focusRingWidth

    let size: CGSize
    /// The bordered box, inside the ring margin.
    let chrome: CGRect
    /// Where the text field sits, inside the chrome's padding.
    let text: CGRect
    let ring: GraphCanvasFocusRing

    init(width: CGFloat, font: NSFont) {
        let height = ceil(
            PVTextMetrics.fontLineHeight(font) + 2 * Self.paddingY + 2 * Self.ringMargin
        )
        size = CGSize(width: width, height: height)
        chrome = CGRect(origin: .zero, size: size).insetBy(dx: Self.ringMargin, dy: Self.ringMargin)
        text = chrome.insetBy(dx: Self.paddingX, dy: Self.paddingY)
        ring = GraphCanvasFocusRing(around: chrome, cornerRadius: PVRadius.sm)
    }
}
