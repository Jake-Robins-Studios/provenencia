import AppKit
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasInputTests {
    @Test func commandsMapReturnAndEscapeOnly() {
        #expect(GraphCanvasControlCommand(selector: #selector(NSResponder.insertNewline(_:))) == .submit)
        #expect(GraphCanvasControlCommand(selector: #selector(NSResponder.cancelOperation(_:))) == .cancel)
        #expect(GraphCanvasControlCommand(selector: #selector(NSResponder.insertTab(_:))) == nil)
        #expect(GraphCanvasControlCommand(selector: #selector(NSResponder.insertBacktab(_:))) == nil)
        #expect(GraphCanvasControlCommand(selector: #selector(NSResponder.moveUp(_:))) == nil)
    }

    @Test func tabSelectors() {
        #expect(GraphCanvasKey(selector: #selector(NSResponder.insertTab(_:))) == .tab)
        #expect(GraphCanvasKey(selector: #selector(NSResponder.insertBacktab(_:))) == .backTab)
    }

    @Test func keysChange() {
        #expect(GraphCanvasKeysChange(direction: .selectingNext) == .gained(arrival: .next))
        #expect(GraphCanvasKeysChange(direction: .selectingPrevious) == .gained(arrival: .previous))
        #expect(GraphCanvasKeysChange(direction: .directSelection) == .gained(arrival: nil))
        #expect(GraphCanvasKeysChange(direction: .selectingNext, navigation: false) == .gained(arrival: nil, navigation: false))
    }

    @Test func layoutStacksPaddingAndRing() {
        let font = PVFont.nsBody(size: 13)
        let layout = GraphCanvasInputLayout(width: 200, font: font)
        let margin = GraphCanvasInputLayout.ringMargin
        let padding = GraphCanvasInputLayout.paddingY
        #expect(layout.size.width == 200)
        #expect(layout.size.height == ceil(PVTextMetrics.fontLineHeight(font) + 2 * padding + 2 * margin))
        #expect(layout.chrome == CGRect(origin: .zero, size: layout.size).insetBy(dx: margin, dy: margin))
        #expect(layout.chrome.contains(layout.text))
        #expect(layout.text == layout.chrome.insetBy(dx: GraphCanvasInputLayout.paddingX, dy: padding))

        // The ring's stroke, half its width either side of its rect, stays inside the input.
        let half = GraphCanvasFocusRing.width / 2
        let stroke = layout.ring.rect.insetBy(dx: -half, dy: -half)
        #expect(CGRect(origin: .zero, size: layout.size).contains(stroke))
    }

    @Test func focusRingStrokesOutsideItsTarget() {
        let target = CGRect(x: 10, y: 10, width: 100, height: 30)
        let ring = GraphCanvasFocusRing(around: target, cornerRadius: 6)
        #expect(ring.rect == target.insetBy(dx: -GraphCanvasFocusRing.width / 2, dy: -GraphCanvasFocusRing.width / 2))
        #expect(ring.cornerRadius == 6 + GraphCanvasFocusRing.width / 2)
    }

    @Test(arguments: [true, false], [true, false])
    func ringShowsOnlyWhenFocusedAndEnabled(focused: Bool, enabled: Bool) {
        let state = GraphCanvasControlState(isFocused: focused, isEnabled: enabled)
        #expect(state.showsRing == (focused && enabled))
    }

    @Test func flatStyleHasNoRing() {
        let font = PVFont.nsBody(size: 13)
        let boxed = GraphCanvasInputLayout(width: 200, font: font)
        let flat = GraphCanvasInputLayout(width: 200, font: font, style: .flat)
        #expect(boxed.paintsRing)
        #expect(!flat.paintsRing)
        // The text spans the width: no margin, no padding.
        #expect(flat.text.minX == 0 && flat.text.width == 200)
        #expect(flat.text.width > boxed.text.width)
        // Less room over and under the text than the boxed input, which needs it for its box.
        let padding = GraphCanvasInputLayout.flatPaddingY
        #expect(flat.size.height == ceil(PVTextMetrics.fontLineHeight(font) + 2 * padding))
        #expect(flat.text == CGRect(origin: .zero, size: flat.size).insetBy(dx: 0, dy: padding))
    }
}
