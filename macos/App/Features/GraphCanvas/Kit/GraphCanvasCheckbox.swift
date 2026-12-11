import AppKit
import SwiftUI

/// A canvas checkbox's look: the box, its check and its label, passed in by the host so a card
/// sets its own label font. ``standard`` is the kit's default.
struct GraphCanvasCheckboxStyle: Equatable {
    var boxSize: CGFloat
    var cornerRadius: CGFloat
    /// The gap between the box and its label.
    var gap: CGFloat
    /// The box's edge while unchecked.
    var edge: Color
    /// The box's fill and edge while checked.
    var checkedFill: Color
    /// The check's colour, and its size, centred in the box.
    var checkColor: Color
    var checkSize: CGFloat
    var labelFont: NSFont
    var labelKern: CGFloat
    var labelUppercased: Bool
    var labelColor: Color

    static var standard: GraphCanvasCheckboxStyle {
        GraphCanvasCheckboxStyle(
            boxSize: 12, cornerRadius: 3, gap: 5,
            edge: PVColor.textSecondary, checkedFill: PVColor.accent,
            checkColor: PVColor.accentForeground, checkSize: 9,
            labelFont: PVFont.nsMono(size: 9), labelKern: 0.7, labelUppercased: true,
            labelColor: PVColor.textSecondary
        )
    }
}

/// Where a canvas checkbox's box, label and ring sit. The ring sits in a margin around the box,
/// so the whole checkbox is `size`.
struct GraphCanvasCheckboxLayout: Equatable {
    let size: CGSize
    /// The box, inside the ring margin.
    let box: CGRect
    /// The label, to the box's trailing side, centred on its height.
    let labelRect: CGRect
    /// Strokes outside the box, at its radius.
    let ring: GraphCanvasFocusRing

    @MainActor
    init(label: String, style: GraphCanvasCheckboxStyle) {
        let margin = GraphCanvasFocusRing.width
        let text = style.labelUppercased ? label.uppercased() : label
        let labelWidth = PVTextMetrics.textWidth(text, font: style.labelFont, kern: style.labelKern)
        let labelHeight = PVTextMetrics.maxHeight(font: style.labelFont, lines: 1)
        size = CGSize(
            width: style.boxSize + style.gap + labelWidth + 2 * margin, height: style.boxSize + 2 * margin
        )
        box = CGRect(x: margin, y: margin, width: style.boxSize, height: style.boxSize)
        labelRect = CGRect(
            x: box.maxX + style.gap, y: ((size.height - labelHeight) / 2).rounded(),
            width: labelWidth, height: labelHeight
        )
        ring = GraphCanvasFocusRing(around: box, cornerRadius: style.cornerRadius)
    }
}

/// A canvas checkbox's value, focus and whether it is enabled.
struct GraphCanvasCheckboxState: Equatable {
    var isOn = false
    var control = GraphCanvasControlState()

    /// Flips the value. False, and unchanged, while disabled.
    mutating func flip() -> Bool {
        guard control.isEnabled else { return false }
        isOn.toggle()
        return true
    }
}
