import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasCheckboxHostedTests {
    private final class Log {
        var changes: [Bool] = []
        var commands: [GraphCanvasControlCommand] = []
    }

    private struct Rig {
        let window: NSWindow
        let content: GraphCanvasLiveContentView
        let checkbox: GraphCanvasCheckboxView
        let input: GraphCanvasInputView
        let log: Log
    }

    private func rig(isOn: Bool = false) -> Rig {
        let content = GraphCanvasLiveContentView(frame: CGRect(x: 0, y: 0, width: 240, height: 120))
        let checkbox = GraphCanvasCheckboxView(
            isOn: isOn, label: "Negative", style: .standard, accessibilityHelp: "The record says this is not so"
        )
        checkbox.frame.origin = CGPoint(x: 12, y: 12)
        let input = makeCanvasInput(label: "Line")
        input.frame.origin = CGPoint(x: 12, y: 60)
        content.addSubview(checkbox)
        content.addSubview(input)
        content.stops = [checkbox, input.keyView]
        let log = Log()
        checkbox.onChange = { log.changes.append($0) }
        checkbox.onCommand = { log.commands.append($0) }
        let window = hostInBorderlessWindow(nsView: content, size: content.frame.size)
        return Rig(window: window, content: content, checkbox: checkbox, input: input, log: log)
    }

    /// A press at `down` and a release at `up`, both in the checkbox's coordinates; by default the
    /// middle of the box for both.
    private func click(
        _ checkbox: GraphCanvasCheckboxView, in window: NSWindow, down: CGPoint? = nil, up: CGPoint? = nil
    ) {
        let middle = CGPoint(x: checkbox.layout.box.midX, y: checkbox.layout.box.midY)
        for (type, spot) in [(NSEvent.EventType.leftMouseDown, down ?? middle), (.leftMouseUp, up ?? middle)] {
            let event = NSEvent.mouseEvent(
                with: type, location: checkbox.convert(spot, to: nil), modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            )!
            if type == .leftMouseDown { checkbox.mouseDown(with: event) } else { checkbox.mouseUp(with: event) }
        }
    }

    @Test func clickFlips() {
        let rig = rig()
        click(rig.checkbox, in: rig.window)
        #expect(rig.checkbox.isOn)
        #expect(rig.log.changes == [true])
        click(rig.checkbox, in: rig.window)
        #expect(!rig.checkbox.isOn)
        #expect(rig.log.changes == [true, false])
    }

    @Test func releaseOutsideDoesNotFlip() {
        let rig = rig()
        click(rig.checkbox, in: rig.window, up: CGPoint(x: -20, y: -20))
        #expect(!rig.checkbox.isOn)
        #expect(rig.log.changes.isEmpty)
        // A release with no press of its own (a drag that ended here) flips nothing either.
        let up = NSEvent.mouseEvent(
            with: .leftMouseUp, location: rig.checkbox.convert(CGPoint(x: 10, y: 10), to: nil), modifierFlags: [],
            timestamp: 0, windowNumber: rig.window.windowNumber, context: nil, eventNumber: 0,
            clickCount: 1, pressure: 1
        )!
        rig.checkbox.mouseUp(with: up)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func codeSetIsSilent() {
        let rig = rig()
        rig.checkbox.isOn = true
        #expect(rig.checkbox.isOn)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func spaceFlipsWhenFocused() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.checkbox)
        #expect(rig.window.firstResponder === rig.checkbox)
        #expect(rig.checkbox.state.control.showsRing)
        pressKey(.space, in: rig.window)
        #expect(rig.checkbox.isOn)
        #expect(rig.log.changes == [true])
        #expect(rig.checkbox.state.control.showsRing)
    }

    @Test func spaceFlipsOnceWithCapsLockAndIgnoresRepeats() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.checkbox)
        pressKey(" ", keyCode: 49, modifiers: .capsLock, in: rig.window)
        #expect(rig.log.changes == [true])
        pressKey(" ", keyCode: 49, modifiers: .capsLock, isARepeat: true, in: rig.window)
        pressKey(" ", keyCode: 49, isARepeat: true, in: rig.window)
        #expect(rig.log.changes == [true])
        #expect(rig.checkbox.isOn)
    }

    @Test func returnAndEscapeAreCommands() {
        let rig = rig(isOn: true)
        rig.window.makeFirstResponder(rig.checkbox)
        pressKey(.return, in: rig.window)
        #expect(rig.log.commands == [.submit])
        pressKey(.escape, in: rig.window)
        #expect(rig.log.commands == [.submit, .cancel])
        #expect(rig.checkbox.isOn)
        #expect(rig.log.changes.isEmpty)
    }

    @Test func takesFocusWithoutKeyboardNavigation() {
        let rig = rig()
        #expect(rig.checkbox.canBecomeKeyView)
        rig.window.makeFirstResponder(rig.checkbox)
        #expect(rig.window.firstResponder === rig.checkbox)
        #expect(rig.checkbox.state.control.showsRing)
        // Tab from the input lands on the checkbox, and Tab from it comes back.
        rig.window.makeFirstResponder(rig.input.keyView)
        pressKey(.tab, in: rig.window)
        #expect(rig.window.firstResponder === rig.checkbox)
    }

    @Test func clickOnTheLabelFlips() {
        let rig = rig()
        let label = CGPoint(x: rig.checkbox.layout.labelRect.midX, y: rig.checkbox.layout.labelRect.midY)
        click(rig.checkbox, in: rig.window, down: label, up: label)
        #expect(rig.checkbox.isOn)
        #expect(rig.log.changes == [true])
        #expect(rig.window.firstResponder !== rig.checkbox)
    }

    @Test func disabledRefusesFocus() {
        let rig = rig()
        rig.checkbox.isEnabled = false
        rig.window.makeFirstResponder(rig.checkbox)
        #expect(rig.window.firstResponder !== rig.checkbox)
        click(rig.checkbox, in: rig.window)
        #expect(!rig.checkbox.isOn)
        #expect(rig.log.changes.isEmpty)
        #expect(!rig.checkbox.accessibilityPerformPress())
        #expect(!rig.checkbox.isOn)
    }

    @Test func tabMovesOn() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.checkbox)
        pressKey(.tab, in: rig.window)
        let editor = rig.window.firstResponder as? NSText
        #expect(editor?.delegate as? NSView === rig.input.keyView)
        pressKey(.shiftTab, in: rig.window)
        #expect(rig.window.firstResponder === rig.checkbox)
    }

    @Test func accessibilityReadsAndPresses() {
        let rig = rig()
        #expect(rig.checkbox.isAccessibilityElement())
        #expect(rig.checkbox.accessibilityLabel() == "Negative")
        #expect(rig.checkbox.accessibilityRole() == .checkBox)
        #expect(rig.checkbox.accessibilitySubrole() == nil)
        #expect(rig.checkbox.accessibilityHelp() == "The record says this is not so")
        #expect((rig.checkbox.accessibilityValue() as? NSNumber)?.intValue == 0)

        #expect(rig.checkbox.accessibilityPerformPress())
        #expect(rig.checkbox.isOn)
        #expect((rig.checkbox.accessibilityValue() as? NSNumber)?.intValue == 1)
        #expect(rig.log.changes == [true])
    }
}
