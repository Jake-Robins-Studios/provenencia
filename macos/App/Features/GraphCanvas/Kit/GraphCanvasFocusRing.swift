import AppKit

/// The focus ring around a canvas control or card, as a pure value with a paint
/// method.
///
/// It strokes outside its target, so it never covers the target's text (the
/// design system's `pvFocusRing` strokes inside). The owner of focus decides
/// when to paint it: a painted card and a live input draw it alike.
struct GraphCanvasFocusRing: Equatable {
    /// The stroke width: the design system's focus ring width.
    static let width = PVElevation.focusRingWidth

    /// The stroke's centerline: the target outset by half the width.
    let rect: CGRect
    /// The centerline's corner radius: the target's plus half the width.
    let cornerRadius: CGFloat

    init(around target: CGRect, cornerRadius: CGFloat) {
        rect = target.insetBy(dx: -Self.width / 2, dy: -Self.width / 2)
        self.cornerRadius = cornerRadius + Self.width / 2
    }

    /// Strokes the ring in `PVColor.borderFocus` at the design system's ring opacity.
    @MainActor
    func paint(_ painter: PVPainter) {
        painter.strokeRound(
            rect,
            radius: cornerRadius,
            PVColor.borderFocus.opacity(PVElevation.focusRingOpacity),
            width: Self.width
        )
    }
}
