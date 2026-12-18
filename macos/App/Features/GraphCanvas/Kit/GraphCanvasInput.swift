import AppKit

/// How a canvas input looks: `.boxed` is the design system's input (a box and a focus ring);
/// `.flat` is a line of text on a 1 pt underline with no box and no ring, for a host that
/// draws the focus mark itself (a card's open row).
enum GraphCanvasInputStyle: Equatable {
    case boxed
    case flat
}

/// Where a canvas input's chrome, text and ring sit, from its width and font.
///
/// The input view paints and places its text field from this, and tests read
/// it without a view. The ring sits in the margin around the chrome, so the
/// whole input is `size`.
struct GraphCanvasInputLayout: Equatable {
    static let paddingX = PVInputChrome.horizontalInset
    static let paddingY: CGFloat = 4
    /// The room over and under a flat input's text: less than the boxed input's, as no box needs it.
    static let flatPaddingY: CGFloat = 2
    /// The margin the ring paints in, around the chrome.
    static let ringMargin = PVElevation.focusRingWidth

    let style: GraphCanvasInputStyle
    let size: CGSize
    /// The bordered box, inside the ring margin.
    let chrome: CGRect
    /// Where the text field sits, inside the chrome's padding.
    let text: CGRect
    let ring: GraphCanvasFocusRing

    /// The ring paints only in the boxed style.
    var paintsRing: Bool { style == .boxed }

    init(width: CGFloat, font: NSFont, style: GraphCanvasInputStyle = .boxed) {
        self.style = style
        let margin = style == .boxed ? Self.ringMargin : 0
        let paddingX = style == .boxed ? Self.paddingX : 0
        let paddingY = style == .boxed ? Self.paddingY : Self.flatPaddingY
        let height = ceil(PVTextMetrics.fontLineHeight(font) + 2 * paddingY + 2 * margin)
        size = CGSize(width: width, height: height)
        chrome = CGRect(origin: .zero, size: size).insetBy(dx: margin, dy: margin)
        text = chrome.insetBy(dx: paddingX, dy: paddingY)
        ring = GraphCanvasFocusRing(around: chrome, cornerRadius: PVRadius.sm)
    }
}
