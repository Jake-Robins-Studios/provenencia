@preconcurrency import AppKit
import SwiftUI

/// Makes the window's close ask as Quit does. The app has one workspace window and closing it
/// quits, so the red button, ⌘W and Window ▸ Close all reach `windowShouldClose`: this answers
/// false and quits through `NSApp.terminate`, which asks the window's leave check
/// (`ProvenenciaAppDelegate.applicationShouldTerminate`). The window then closes with the app.
///
/// It wraps the window's delegate the way `PVTextAreaTabRouter` wraps a text view's: every other
/// delegate message is forwarded to the delegate SwiftUI set, and a wrapped delegate that
/// refuses the close wins, with nothing asked.
///
/// The class is `@MainActor`, so `quit` and `wrapped` are isolated. The two `NSObject` overrides
/// (`responds(to:)`, `forwardingTarget(for:)`) are `nonisolated` because the superclass declares
/// them so, and read `wrapped` through `MainActor.assumeIsolated` because AppKit calls them on the
/// main thread. `PVTextAreaTabRouter` is the older, non-isolated shape of the same wrapper.
@MainActor
final class WindowCloseQuits: NSObject, NSWindowDelegate {
    private weak var wrapped: NSWindowDelegate?
    private let quit: @MainActor () -> Void

    /// `quit` runs on a later turn by default, so `windowShouldClose` has answered by then.
    init(quit: @escaping @MainActor () -> Void = { Task { @MainActor in NSApp.terminate(nil) } }) {
        self.quit = quit
    }

    /// Becomes `window`'s delegate, wrapping the one it has. Idempotent; a window has one router,
    /// the first that claimed it.
    func attach(to window: NSWindow) {
        if window.delegate is WindowCloseQuits { return }
        wrapped = window.delegate
        window.delegate = self
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if wrapped?.windowShouldClose?(sender) == false { return false }
        quit()
        return false
    }

    nonisolated override func responds(to aSelector: Selector!) -> Bool {
        if super.responds(to: aSelector) { return true }
        return MainActor.assumeIsolated { wrapped?.responds(to: aSelector) ?? false }
    }

    nonisolated override func forwardingTarget(for aSelector: Selector!) -> Any? {
        let target = MainActor.assumeIsolated { wrapped }
        if let target, target.responds(to: aSelector) { return target }
        return super.forwardingTarget(for: aSelector)
    }
}

/// Hosts a `WindowCloseQuits` on the window the view lands in. SwiftUI may install its own
/// delegate after the view first reaches the window, so it attaches again on the next turn.
private struct WindowCloseQuitsAttacher: NSViewRepresentable {
    @MainActor
    func makeNSView(context: Context) -> NSView {
        AttachingView()
    }

    @MainActor
    func updateNSView(_: NSView, context: Context) {}

    @MainActor
    private final class AttachingView: NSView {
        private let router = WindowCloseQuits()

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attach()
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated { self?.attach() }
            }
        }

        private func attach() {
            guard let window else { return }
            router.attach(to: window)
        }
    }
}

extension View {
    /// Makes the hosting window's close ask as Quit does. Attach once, near the root of the
    /// window's content, beside `pvAlignsTrafficLights()`.
    func pvWindowCloseQuits() -> some View {
        background(WindowCloseQuitsAttacher())
    }
}
