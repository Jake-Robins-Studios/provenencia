import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// Hosts `view` in a borderless window so layout, `.task` and geometry
/// callbacks run. The hosting view is sized after it becomes the content view.
/// The window is never shown. Mark the suite `.hostedWindows`: the trait keeps
/// the window alive for the test and closes it when the test ends. The helper does not
/// force layout: call `layoutSubtreeIfNeeded()` on the returned host, then assert.
@MainActor
@discardableResult
func hostInBorderlessWindow<V: View>(
    _ view: V,
    windowSize: CGSize,
    hostSize: CGSize? = nil
) -> (NSWindow, NSHostingView<V>) {
    let host = NSHostingView(rootView: view)
    let window = testWindow(size: windowSize)
    window.contentView = host
    host.frame = NSRect(origin: .zero, size: hostSize ?? windowSize)
    return (window, host)
}

/// The first view of `type` in `view`'s tree, `view` itself included.
@MainActor
func descendant<V: NSView>(_ type: V.Type, in view: NSView) -> V? {
    if let match = view as? V { return match }
    return view.subviews.lazy.compactMap { descendant(type, in: $0) }.first
}

/// Lays `host` out until `condition` holds. The 10 s are only how long a failure takes.
@MainActor
func eventually(_ host: NSView, _ condition: () -> Bool) async -> Bool {
    await waitUntil(timeout: .seconds(10)) {
        host.layoutSubtreeIfNeeded()
        return condition()
    }
}

/// Hosts an AppKit `view` as the content view of a borderless window of `size`.
/// Never shown; the `.hostedWindows` trait closes it.
@MainActor
@discardableResult
func hostInBorderlessWindow(nsView view: NSView, size: CGSize) -> NSWindow {
    let window = testWindow(size: size)
    window.contentView = view
    return window
}

/// The one builder for test windows: never ordered in, tracked by the
/// `.hostedWindows` trait.
@MainActor
@discardableResult
func testWindow(size: CGSize, styleMask: NSWindow.StyleMask = .borderless) -> NSWindow {
    trackTestWindow(
        NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )
    )
}

/// Registers `window` with the running test's tracker so the trait closes it.
/// Without the `.hostedWindows` trait the test records an issue.
@MainActor
@discardableResult
func trackTestWindow<W: NSWindow>(_ window: W) -> W {
    if let windows = HostedWindowScope.current {
        windows.register(window)
    } else {
        Issue.record("Build test windows under the .hostedWindows trait.")
    }
    return window
}

/// The windows one test built; closed and dropped when the test ends.
@MainActor
final class HostedWindows {
    private(set) var windows: [NSWindow] = []

    func register(_ window: NSWindow) {
        window.isReleasedWhenClosed = false
        windows.append(window)
    }

    func closeAll() {
        windows.forEach { $0.close() }
        windows.removeAll()
    }
}

enum HostedWindowScope {
    @TaskLocal static var current: HostedWindows?
}

/// Gives each test case its own `HostedWindows` and closes it after the body,
/// passing or throwing.
struct HostedWindowsTrait: TestTrait, SuiteTrait, TestScoping {
    var isRecursive: Bool { true }

    func scopeProvider(for test: Test, testCase: Test.Case?) -> Self? {
        testCase == nil ? nil : self
    }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        let windows = HostedWindows()
        do {
            try await HostedWindowScope.$current.withValue(windows) { try await function() }
        } catch {
            await windows.closeAll()
            throw error
        }
        await windows.closeAll()
    }
}

extension Trait where Self == HostedWindowsTrait {
    static var hostedWindows: Self { Self() }
}

/// Sends one `keyDown` (no `keyUp`) through `window.sendEvent`, so the key goes
/// down the responder chain and the field editor as a researcher's does. It
/// does not set first responder: do that first. Use it where the key path is
/// the behavior under test. Return is `"\r"` 36, Tab `"\t"` 48, Shift-Tab
/// `"\u{19}"` 48 with `.shift`, Escape `"\u{1b}"` 53.
@MainActor
func pressKey(
    _ characters: String,
    keyCode: UInt16,
    modifiers: NSEvent.ModifierFlags = [],
    isARepeat: Bool = false,
    in window: NSWindow
) {
    guard let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
        windowNumber: window.windowNumber, context: nil, characters: characters,
        charactersIgnoringModifiers: characters, isARepeat: isARepeat, keyCode: keyCode
    )
    else {
        Issue.record("Could not make a key event for \(characters.debugDescription).")
        return
    }
    window.sendEvent(event)
}

/// A click on `view` routed as `NSWindow.sendEvent` routes it for a shown window (the test window
/// never is, so `sendEvent` itself drops it): each event is posted and dequeued, so it is
/// `NSApp.currentEvent`; the hit view becomes first responder when it accepts, then takes the press;
/// the release goes to the view the press went to. `point` and `releaseAt` are in `view`'s
/// coordinates; both default to its centre.
@MainActor
func click(_ view: NSView, at point: CGPoint? = nil, releaseAt release: CGPoint? = nil, in window: NSWindow) {
    let middle = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
    var pressed: NSView?
    for (type, spot) in [(NSEvent.EventType.leftMouseDown, point ?? middle), (.leftMouseUp, release ?? point ?? middle)] {
        guard let made = NSEvent.mouseEvent(
            with: type, location: view.convert(spot, to: nil), modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )
        else {
            Issue.record("Could not make a mouse event.")
            return
        }
        NSApp.postEvent(made, atStart: true)
        let event = NSApp.nextEvent(matching: .any, until: .distantPast, inMode: .default, dequeue: true) ?? made
        if type == .leftMouseDown {
            guard let content = window.contentView, let frame = content.superview,
                  let hit = content.hitTest(frame.convert(event.locationInWindow, from: nil))
            else {
                Issue.record("The press hit nothing in the window.")
                return
            }
            guard hit.isDescendant(of: view) else {
                Issue.record("The press hit \(NSStringFromClass(Swift.type(of: hit))), not the clicked view or one inside it.")
                return
            }
            pressed = hit
            if hit.acceptsFirstResponder { window.makeFirstResponder(hit) }
            hit.mouseDown(with: event)
        } else {
            pressed?.mouseUp(with: event)
        }
    }
}

/// A key `pressKey(_:in:)` sends, with its characters, key code and modifiers.
enum TestKey {
    case `return`, tab, shiftTab, escape, up, down, left, right, home, end, space

    var characters: String {
        switch self {
        case .return: "\r"
        case .tab: "\t"
        case .shiftTab: "\u{19}"
        case .escape: "\u{1b}"
        case .up: "\u{F700}"
        case .down: "\u{F701}"
        case .left: "\u{F702}"
        case .right: "\u{F703}"
        case .home: "\u{F729}"
        case .end: "\u{F72B}"
        case .space: " "
        }
    }

    var keyCode: UInt16 {
        switch self {
        case .return: 36
        case .tab, .shiftTab: 48
        case .escape: 53
        case .up: 126
        case .down: 125
        case .left: 123
        case .right: 124
        case .home: 115
        case .end: 119
        case .space: 49
        }
    }

    var modifiers: NSEvent.ModifierFlags {
        switch self {
        case .shiftTab: .shift
        case .up, .down, .left, .right, .home, .end: [.numericPad, .function]
        default: []
        }
    }
}

@MainActor
func pressKey(_ key: TestKey, in window: NSWindow) {
    pressKey(key.characters, keyCode: key.keyCode, modifiers: key.modifiers, in: window)
}

/// A canvas input at `width` for the hosted canvas tests.
@MainActor
func makeCanvasInput(label: String, width: CGFloat = 200) -> GraphCanvasInputView {
    let font = PVFont.nsBody(size: 13)
    return GraphCanvasInputView(
        layout: GraphCanvasInputLayout(width: width, font: font),
        font: font, text: "", placeholder: "", accessibilityLabel: label
    )
}

/// Types `text` into the window's first responder, one key per character.
@MainActor
func typeText(_ text: String, in window: NSWindow) {
    for character in text {
        pressKey(String(character), keyCode: 0, in: window)
    }
}

/// The main-queue work enqueued before this call has run.
@MainActor
func mainQueueTurn() async {
    await withCheckedContinuation { turn in DispatchQueue.main.async { turn.resume() } }
}

/// A 240 pt canvas picker offering `options`, in a hosted window whose frame origin is the main
/// screen's `visibleFrame` (`midX`, `maxY − 200`), so its list has room below it. The picker's
/// label and placeholder are "Property" and its empty line is "none: <query>".
@MainActor
func makeCanvasPicker(options: [PVComboBoxOption]) -> (picker: GraphCanvasPickerView, window: NSWindow) {
    let picker = GraphCanvasPickerView(
        width: 240, font: PVFont.nsBody(size: 13), placeholder: "Property",
        accessibilityLabel: "Property", emptyLine: { "none: \($0)" }
    )
    picker.options = options
    let container = NSView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
    container.addSubview(picker)
    picker.frame.origin = CGPoint(x: 20, y: 20)
    // The Mac's own mouse is not the test's: no button is held when the list opens.
    descendant(PVPopupWatcherView.self, in: picker)?.heldMouseButtons = { 0 }
    let window = hostInBorderlessWindow(nsView: container, size: container.frame.size)
    let visible = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
    window.setFrameOrigin(CGPoint(x: visible.midX, y: visible.maxY - 200))
    return (picker, window)
}
