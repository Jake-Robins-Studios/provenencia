import AppKit
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasCheckboxTests {
    @Test func layoutHoldsBoxAndLabel() {
        let style = GraphCanvasCheckboxStyle.standard
        let layout = GraphCanvasCheckboxLayout(label: "Negative", style: style)
        let ring = GraphCanvasFocusRing.width
        let labelWidth = PVTextMetrics.textWidth("NEGATIVE", font: style.labelFont, kern: style.labelKern)
        #expect(layout.box == CGRect(x: 3, y: 3, width: 12, height: 12))
        #expect(layout.labelRect.minX == layout.box.maxX + 5)
        #expect(layout.labelRect.width == labelWidth)
        #expect(layout.size == CGSize(width: 12 + 5 + labelWidth + 2 * ring, height: 18))
        #expect(layout.ring.rect == layout.box.insetBy(dx: -ring / 2, dy: -ring / 2))
        #expect(layout.ring.cornerRadius == 3 + ring / 2)
    }

    @Test func flipRefusedWhenDisabled() {
        var state = GraphCanvasCheckboxState()
        let flipped = state.flip()
        #expect(flipped)
        #expect(state.isOn)

        state.control.isEnabled = false
        let refused = state.flip()
        #expect(!refused)
        #expect(state.isOn)
    }
}
