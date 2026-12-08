import AppKit

/// Where a canvas toggle's track, thumb and ring sit. The track and thumb are the design
/// system switch's (`PVSwitch.trackSize`, `thumbDiameter`, `thumbInset`); the ring sits in a
/// margin around the track, so the whole toggle is `size`.
struct GraphCanvasToggleLayout: Equatable {
    let size: CGSize
    /// The track, inside the ring margin.
    let track: CGRect
    /// Strokes outside the track, at the radius of its ends.
    let ring: GraphCanvasFocusRing

    init() {
        let margin = GraphCanvasFocusRing.width
        let trackSize = PVSwitch.trackSize
        size = CGSize(width: trackSize.width + 2 * margin, height: trackSize.height + 2 * margin)
        track = CGRect(origin: CGPoint(x: margin, y: margin), size: trackSize)
        ring = GraphCanvasFocusRing(around: track, cornerRadius: trackSize.height / 2)
    }

    /// The thumb in view coordinates: at the leading end when off, the trailing end when on.
    func thumb(isOn: Bool) -> CGRect {
        let diameter = PVSwitch.thumbDiameter
        let inset = PVSwitch.thumbInset
        let x = isOn ? track.width - diameter - inset : inset
        return CGRect(
            x: track.minX + x, y: track.minY + (track.height - diameter) / 2,
            width: diameter, height: diameter
        )
    }
}

/// A canvas toggle's value, focus and whether it is enabled.
struct GraphCanvasToggleState: Equatable {
    var isOn = false
    var control = GraphCanvasControlState()

    /// Flips the value. False, and unchanged, while disabled.
    mutating func flip() -> Bool {
        guard control.isEnabled else { return false }
        isOn.toggle()
        return true
    }
}
