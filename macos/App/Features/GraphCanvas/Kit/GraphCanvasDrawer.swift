import AppKit
import SwiftUI

/// How a canvas drawer looks and hangs: the shell a picker's floating list and a message panel
/// share. A drawer is a bordered, rounded panel framed under an anchor rect; `.standard` is the
/// design system's popup look and `.drawer(_:)` a kind-tinted one that hangs flush from the card's
/// open row.
struct GraphCanvasDrawerStyle: Equatable {
    var fill: Color
    /// The colour of the drawer's edge line, 1 pt.
    var edge: Color
    /// Space kept clear on each side of the anchor: the drawer is narrower by twice it.
    var inset: CGFloat
    /// The top edge is open (no line, square corners): the drawer hangs from what it opens under.
    var opensFromTop: Bool

    static let standard = GraphCanvasDrawerStyle(
        fill: PVColor.surfaceCard, edge: PVColor.borderDefault, inset: 0, opensFromTop: false
    )

    /// A drawer on a kind's tint; its line is the kind's, or `edge` when the host gives one.
    static func drawer(_ kind: PVKindColors, edge: Color? = nil) -> GraphCanvasDrawerStyle {
        GraphCanvasDrawerStyle(fill: kind.tint, edge: edge ?? kind.line, inset: 12, opensFromTop: true)
    }

    /// Whether the drawer's panel casts the system shadow. A drawer hanging from a row is one shape
    /// with it, so it casts none: a shadow would outline its open top.
    var hasShadow: Bool { !opensFromTop }

    // MARK: Placement

    /// The screen frame of a drawer `contentHeight` tall hanging from `rect` (in `view`'s own
    /// coordinates), less the inset on each side; nil without a window or room. `anchor` is the
    /// view the popup follows. A drawer that opens from the top hangs flush: no gap.
    @MainActor
    func screenFrame(hangingFrom rect: CGRect, in view: NSView, anchor: NSView, contentHeight: CGFloat) -> CGRect? {
        guard let window = view.window else { return nil }
        let hung = rect.insetBy(dx: inset, dy: 0)
        var onScreen = window.convertToScreen(view.convert(hung, to: nil))
        if opensFromTop { onScreen.origin.y += PVPopupListPlacement.gap }
        return PVPopupListPlacement.screenFrame(
            anchor: anchor, anchorRect: onScreen, width: hung.width, alignment: .leading,
            contentHeight: contentHeight, maxHeight: contentHeight
        )
    }

    // MARK: Painting

    /// The shell's shape in a view's flipped bounds: the bounds, with an open top drawn past the
    /// top and clipped away.
    func shape(in bounds: CGRect) -> CGRect {
        opensFromTop
            ? CGRect(x: 0, y: -PVRadius.md, width: bounds.width, height: bounds.height + PVRadius.md)
            : bounds
    }

    /// Fills the shell.
    @MainActor
    func fillShell(in bounds: CGRect, painter: PVPainter) {
        painter.beginClip(bounds, radius: 0)
        painter.fillRound(shape(in: bounds), radius: PVRadius.md, fill)
        painter.endClip()
    }

    /// Strokes the shell's edge.
    @MainActor
    func strokeShell(in bounds: CGRect, painter: PVPainter) {
        painter.beginClip(bounds, radius: 0)
        painter.strokeRound(shape(in: bounds).insetBy(dx: 0.5, dy: 0.5), radius: PVRadius.md, edge, width: 1)
        painter.endClip()
    }
}
