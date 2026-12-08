import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct PVPopupWindowHostTests {
    @Test func appKitContentIsThePanelContent() {
        let anchor = NSView(frame: CGRect(x: 10, y: 10, width: 100, height: 20))
        let parent = hostInBorderlessWindow(nsView: anchor, size: CGSize(width: 200, height: 100))
        let content = NSView(frame: CGRect(x: 0, y: 0, width: 100, height: 40))
        let host = PVPopupWindowHost(hasShadow: true, content: content)
        host.anchor = anchor
        defer { host.tearDown() }

        host.show(at: CGRect(x: 0, y: 0, width: 100, height: 40))
        #expect(host.isShown)
        #expect(parent.childWindows?.first?.contentView === content)

        host.hide()
        #expect(!host.isShown)
    }
}
