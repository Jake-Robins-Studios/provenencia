import AppKit
import Testing
@testable import Provenencia

/// A delegate SwiftUI might have set: counts resizes and answers the close as told.
@MainActor
private final class StubDelegate: NSObject, NSWindowDelegate {
    var resizes = 0
    var answer: Bool?

    func windowDidResize(_ notification: Notification) {
        resizes += 1
    }
}

@MainActor
private final class RefusingDelegate: NSObject, NSWindowDelegate {
    func windowShouldClose(_ sender: NSWindow) -> Bool { false }
    func windowDidResize(_ notification: Notification) {}
}

@Suite(.hostedWindows)
@MainActor
struct WindowCloseQuitsTests {
    private func closableWindow() -> NSWindow {
        testWindow(size: CGSize(width: 200, height: 100), styleMask: [.titled, .closable])
    }

    /// T-4 (D-7, AC-1.4).
    @Test func closeAsksToQuit() {
        var quits = 0
        let router = WindowCloseQuits(quit: { quits += 1 })
        let window = closableWindow()
        let stub = StubDelegate()
        window.delegate = stub

        router.attach(to: window)
        #expect(window.delegate === router)
        #expect(!router.windowShouldClose(window))
        #expect(quits == 1)
        #expect(router.responds(to: #selector(NSWindowDelegate.windowDidResize(_:))))
    }

    @Test func aWrappedRefusalWins() {
        var quits = 0
        let router = WindowCloseQuits(quit: { quits += 1 })
        let window = closableWindow()
        let refusing = RefusingDelegate()
        window.delegate = refusing

        router.attach(to: window)
        #expect(window.delegate === router)
        #expect(!router.windowShouldClose(window))
        #expect(quits == 0)
        withExtendedLifetime(refusing) {}
    }

    @Test func attachIsIdempotent() {
        let router = WindowCloseQuits(quit: {})
        let window = closableWindow()
        let stub = StubDelegate()
        window.delegate = stub

        router.attach(to: window)
        router.attach(to: window)
        #expect(window.delegate === router)

        NotificationCenter.default.post(name: NSWindow.didResizeNotification, object: window)
        #expect(stub.resizes == 1)

        // A second router does not wrap the first.
        let other = WindowCloseQuits(quit: {})
        other.attach(to: window)
        #expect(window.delegate === router)
    }
}
