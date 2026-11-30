import AppKit
import SwiftUI

/// How tall a form dialog's scrolling body may grow: the parent window's content height, less a
/// margin above and below the sheet and the dialog's own title and footer. Past it the body scrolls.
enum PVFormDialogBodyCap {
    /// Space kept between the sheet and the parent window's top and bottom edges, each.
    static let windowMargin: CGFloat = PVSpacing.space10
    /// The body never gets shorter than this, however small the window.
    static let minimum: CGFloat = 200
    /// Used before the parent window is known (the sheet's first layout).
    static let fallback: CGFloat = 560

    static func height(parentHeight: CGFloat?, chrome: CGFloat) -> CGFloat {
        guard let parentHeight else { return fallback }
        return max(minimum, parentHeight - windowMargin * 2 - max(chrome, 0))
    }
}

extension View {
    /// Reports the content height of the window this sheet hangs from, now and on each resize.
    /// Nil until the sheet is attached to a parent.
    func pvSheetParentHeight(_ onChange: @escaping (CGFloat?) -> Void) -> some View {
        background(PVSheetParentHeightReader(onChange: onChange))
    }
}

private struct PVSheetParentHeightReader: NSViewRepresentable {
    var onChange: (CGFloat?) -> Void

    func makeNSView(context: Context) -> PVSheetParentHeightView {
        let view = PVSheetParentHeightView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ nsView: PVSheetParentHeightView, context: Context) {
        nsView.onChange = onChange
    }
}

private final class PVSheetParentHeightView: NSView {
    var onChange: (CGFloat?) -> Void = { _ in }
    /// Touched from `deinit`, which is not isolated to the main actor.
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
    private var reported: CGFloat?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        removeObservers()
        guard let window else { return }
        // A sheet's window gains its parent when it is shown, which can follow this call;
        // becoming key, and each parent resize, read it again.
        observe(NSWindow.didBecomeKeyNotification, of: window)
        observe(NSWindow.didResizeNotification, of: window)
        DispatchQueue.main.async { [weak self] in self?.report() }
    }

    private func observe(_ name: NSNotification.Name, of object: NSWindow) {
        observers.append(NotificationCenter.default.addObserver(
            forName: name, object: object, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.report() }
        })
    }

    private var parentObserved: NSWindow?

    private func report() {
        let parent = window?.sheetParent
        if let parent, parent !== parentObserved {
            parentObserved = parent
            observe(NSWindow.didResizeNotification, of: parent)
        }
        let height = parent?.contentLayoutRect.height
        guard height != reported else { return }
        reported = height
        onChange(height)
    }

    private func removeObservers() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        parentObserved = nil
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }
}
