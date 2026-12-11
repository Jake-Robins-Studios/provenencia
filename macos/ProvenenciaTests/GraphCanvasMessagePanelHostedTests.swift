import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasMessagePanelHostedTests {
    @Test func panelFollowsItsAnchor() {
        let anchor = NSView(frame: CGRect(x: 20, y: 20, width: 240, height: 32))
        let container = NSView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        container.addSubview(anchor)
        let window = hostInBorderlessWindow(nsView: container, size: container.frame.size)
        let visible = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        window.setFrameOrigin(CGPoint(x: visible.midX, y: visible.maxY - 200))
        let panel = GraphCanvasMessagePanel(anchor: anchor)

        #expect(panel.frameOnScreen == nil)
        panel.message = "Enter a whole number."
        let shown = panel.frameOnScreen
        #expect(shown != nil)
        let anchorOnScreen = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        // Under the anchor, as wide as it.
        #expect((shown?.maxY ?? 0) <= anchorOnScreen.minY + 1)
        #expect(shown?.width == anchorOnScreen.width)

        window.setFrameOrigin(CGPoint(x: visible.midX - 40, y: visible.maxY - 220))
        panel.sync()
        let moved = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        #expect(panel.frameOnScreen?.minX == moved.minX)

        panel.message = nil
        #expect(panel.frameOnScreen == nil)
    }
}
