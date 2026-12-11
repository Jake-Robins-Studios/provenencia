import AppKit

/// How a canvas input looks: `.boxed` is the design system's input (a box and a focus ring);
/// `.flat` is a line of text on a 1 pt underline with no box and no ring, for a host that
/// draws the focus mark itself (a card's open row); `.label` is bare text on a label's line, with the
/// focus ring around it and no line (the property field on a card's open row).
enum GraphCanvasInputStyle: Equatable {
    case boxed
    case flat
    case label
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

    let style: GraphCanvasInputStyle
    let size: CGSize
    /// The bordered box, inside the ring margin.
    let chrome: CGRect
    /// Where the text field sits, inside the chrome's padding.
    let text: CGRect
    let ring: GraphCanvasFocusRing

    /// The ring paints in the boxed and label styles.
    var paintsRing: Bool { style != .flat }

    init(width: CGFloat, font: NSFont, style: GraphCanvasInputStyle = .boxed) {
        self.style = style
        let margin = style == .flat ? 0 : Self.ringMargin
        let paddingX = style == .boxed ? Self.paddingX : 0
        let paddingY = style == .label ? 0 : Self.paddingY
        let height = ceil(PVTextMetrics.fontLineHeight(font) + 2 * paddingY + 2 * margin)
        size = CGSize(width: width, height: height)
        chrome = CGRect(origin: .zero, size: size).insetBy(dx: margin, dy: margin)
        text = chrome.insetBy(dx: paddingX, dy: paddingY)
        ring = GraphCanvasFocusRing(around: chrome, cornerRadius: PVRadius.sm)
    }
}
