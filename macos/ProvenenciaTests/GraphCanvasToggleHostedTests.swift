import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasToggleHostedTests {
    private final class Log {
        var changes: [Bool] = []
        var commands: [GraphCanvasControlCommand] = []
    }

    private struct Rig {
        let window: NSWindow
        let content: GraphCanvasLiveContentView
        let toggle: GraphCanvasToggleView
        let input: GraphCanvasInputView
        let log: Log
    }

    private func rig(isOn: Bool = false, keyboardNavigation: Bool = true) -> Rig {
        let content = GraphCanvasLiveContentView(frame: CGRect(x: 0, y: 0, width: 240, height: 120))
        content.keyboardNavigation = { keyboardNavigation }
        let toggle = GraphCanvasToggleView(isOn: isOn, accessibilityLabel: "Negative")
        toggle.frame.origin = CGPoint(x: 12, y: 12)
        let input = makeCanvasInput(label: "Line")
        input.frame.origin = CGPoint(x: 12, y: 60)
        content.addSubview(toggle)
        content.addSubview(input)
        content.stops = [toggle, input.keyView]
        let log = Log()
        toggle.onChange = { log.changes.append($0) }
        toggle.onCommand = { log.commands.append($0) }
        let window = hostInBorderlessWindow(nsView: content, size: content.frame.size)
        return Rig(window: window, content: content, toggle: toggle, input: input, log: log)
    }

    /// A press at `down` and a release at `up`, both in the toggle's coordinates; by default the
    /// middle of the track for both.
    private func click(
        _ toggle: GraphCanvasToggleView, in window: NSWindow, down: CGPoint? = nil, up: CGPoint? = nil
    ) {
        let middle = CGPoint(x: toggle.layout.track.midX, y: toggle.layout.track.midY)
        for (type, spot) in [(NSEvent.EventType.leftMouseDown, down ?? middle), (.leftMouseUp, up ?? middle)] {
            let event = NSEvent.mouseEvent(
                with: type, location: toggle.convert(spot, to: nil), modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            )!
            if type == .leftMouseDown { toggle.mouseDown(with: event) } else { toggle.mouseUp(with: event) }
        }
    }

    @Test func clickFlips() {
        let rig = rig()
        click(rig.toggle, in: rig.window)
        #expect(rig.toggle.isOn)
        #expect(rig.log.changes == [true])
        click(rig.toggle, in: rig.window)
        #expect(!rig.toggle.isOn)
        #expect(rig.log.changes == [true, false])
    }

    @Test func releaseOutsideDoesNotFlip() {
        let rig = rig()
        click(rig.toggle, in: rig.window, up: CGPoint(x: -20, y: -20))
        #expect(!rig.toggle.isOn)
        #expect(rig.log.changes.isEmpty)
        // A release with no press of its own (a drag that ended here) flips nothing either.
        let up = NSEvent.mouseEvent(
            with: .leftMouseUp, location: rig.toggle.convert(CGPoint(x: 10, y: 10), to: nil), modifierFlags: [],
            timestamp: 0, windowNumber: rig.window.windowNumber, context: nil, eventNumber: 0,
            clickCount: 1, pressure: 1
        )!
        rig.toggle.mouseUp(with: up)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func codeSetIsSilent() {
        let rig = rig()
        rig.toggle.isOn = true
        #expect(rig.toggle.isOn)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func spaceFlipsWhenFocused() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.toggle)
        #expect(rig.window.firstResponder === rig.toggle)
        #expect(rig.toggle.state.control.showsRing)
        pressKey(.space, in: rig.window)
        #expect(rig.toggle.isOn)
        #expect(rig.log.changes == [true])
        #expect(rig.toggle.state.control.showsRing)
    }

    @Test func spaceFlipsOnceWithCapsLockAndIgnoresRepeats() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.toggle)
        pressKey(" ", keyCode: 49, modifiers: .capsLock, in: rig.window)
        #expect(rig.log.changes == [true])
        pressKey(" ", keyCode: 49, modifiers: .capsLock, isARepeat: true, in: rig.window)
        pressKey(" ", keyCode: 49, isARepeat: true, in: rig.window)
        #expect(rig.log.changes == [true])
        #expect(rig.toggle.isOn)
    }

    @Test func returnAndEscapeAreCommands() {
        let rig = rig(isOn: true)
        rig.window.makeFirstResponder(rig.toggle)
        pressKey(.return, in: rig.window)
        #expect(rig.log.commands == [.submit])
        pressKey(.escape, in: rig.window)
        #expect(rig.log.commands == [.submit, .cancel])
        #expect(rig.toggle.isOn)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func noFocusWithoutKeyboardNavigation() {
        let rig = rig(keyboardNavigation: false)
        rig.window.makeFirstResponder(rig.toggle)
        #expect(rig.window.firstResponder !== rig.toggle)
        #expect(!rig.toggle.canBecomeKeyView)
        // Tab and Shift-Tab from the input never land on the toggle.
        rig.window.makeFirstResponder(rig.input.keyView)
        for key in [TestKey.tab, .shiftTab] {
            pressKey(key, in: rig.window)
            #expect((rig.window.firstResponder as? NSText)?.delegate as? NSView === rig.input.keyView)
        }
        #expect(!rig.toggle.state.control.isFocused)
        click(rig.toggle, in: rig.window)
        #expect(rig.toggle.isOn)
        #expect(rig.window.firstResponder !== rig.toggle)
    }

    @Test func disabledRefusesFocus() {
        let rig = rig()
        rig.toggle.isEnabled = false
        rig.window.makeFirstResponder(rig.toggle)
        #expect(rig.window.firstResponder !== rig.toggle)
        click(rig.toggle, in: rig.window)
        #expect(!rig.toggle.isOn)
        #expect(rig.log.changes.isEmpty)
        #expect(!rig.toggle.accessibilityPerformPress())
        #expect(!rig.toggle.isOn)
    }

    @Test func tabMovesOn() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.toggle)
        pressKey(.tab, in: rig.window)
        let editor = rig.window.firstResponder as? NSText
        #expect(editor?.delegate as? NSView === rig.input.keyView)
        pressKey(.shiftTab, in: rig.window)
        #expect(rig.window.firstResponder === rig.toggle)
    }

    @Test func accessibilityReadsAndPresses() {
        let rig = rig()
        #expect(rig.toggle.isAccessibilityElement())
        #expect(rig.toggle.accessibilityLabel() == "Negative")
        #expect(rig.toggle.accessibilityRole() == .checkBox)
        #expect(rig.toggle.accessibilitySubrole() == .switch)
        #expect((rig.toggle.accessibilityValue() as? NSNumber)?.intValue == 0)

        #expect(rig.toggle.accessibilityPerformPress())
        #expect(rig.toggle.isOn)
        #expect((rig.toggle.accessibilityValue() as? NSNumber)?.intValue == 1)
        #expect(rig.log.changes == [true])
    }
}
