import AppKit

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
