import AppKit
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasToggleTests {
    @Test func thumbMovesWithValue() {
        let layout = GraphCanvasToggleLayout()
        let ring = GraphCanvasFocusRing.width
        #expect(layout.size == CGSize(
            width: PVSwitch.trackSize.width + 2 * ring, height: PVSwitch.trackSize.height + 2 * ring
        ))
        #expect(layout.track.origin == CGPoint(x: ring, y: ring))
        #expect(layout.thumb(isOn: false).minX == ring + 2)
        #expect(layout.thumb(isOn: true).minX == ring + 16)
        #expect(layout.thumb(isOn: true).width == PVSwitch.thumbDiameter)
        #expect(layout.thumb(isOn: false).midY == layout.track.midY)
        #expect(layout.ring.rect == layout.track.insetBy(dx: -ring / 2, dy: -ring / 2))
        #expect(layout.ring.cornerRadius == PVSwitch.trackSize.height / 2 + ring / 2)
    }

    @Test func flipRefusedWhenDisabled() {
        var state = GraphCanvasToggleState()
        let flipped = state.flip()
        #expect(flipped)
        #expect(state.isOn)

        state.control.isEnabled = false
        let refused = state.flip()
        #expect(!refused)
        #expect(state.isOn)
    }
}
