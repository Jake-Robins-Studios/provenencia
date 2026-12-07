import AppKit
import Testing
@testable import Provenencia

@Suite(.hostedWindows)
@MainActor
struct GraphCanvasInputHostedTests {
    private struct Rig {
        let window: NSWindow
        let input: GraphCanvasInputView
        var commands: CommandLog
        var changes: ChangeLog
    }

    private final class CommandLog {
        var commands: [GraphCanvasInputCommand] = []
    }

    private final class ChangeLog {
        var texts: [String] = []
    }

    private func rig(label: String = "Line", enabled: Bool = true) -> Rig {
        let font = PVFont.nsBody(size: 13)
        let input = GraphCanvasInputView(
            layout: GraphCanvasInputLayout(width: 200, font: font),
            font: font, text: "", placeholder: "Placeholder", accessibilityLabel: label
        )
        let commands = CommandLog()
        let changes = ChangeLog()
        input.onCommand = { commands.commands.append($0) }
        input.onTextChange = { changes.texts.append($0) }
        input.isEnabled = enabled
        let container = NSView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        container.addSubview(input)
        input.frame.origin = CGPoint(x: 20, y: 20)
        let window = hostInBorderlessWindow(nsView: container, size: container.frame.size)
        return Rig(window: window, input: input, commands: commands, changes: changes)
    }

    @Test func typingReachesTheInput() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.input.keyView)
        typeText("Farmer", in: rig.window)
        #expect(rig.input.text == "Farmer")
        #expect(rig.changes.texts.last == "Farmer")
    }

    @Test func returnSubmitsAndEscapeCancels() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.input.keyView)
        typeText("ab", in: rig.window)

        pressKey("\r", keyCode: 36, in: rig.window)
        #expect(rig.commands.commands == [.submit])
        #expect(rig.input.text == "ab")
        #expect(rig.input.state.isFocused)

        pressKey("\u{1b}", keyCode: 53, in: rig.window)
        #expect(rig.commands.commands == [.submit, .cancel])
    }

    @Test func focusShowsTheRing() {
        let rig = rig()
        #expect(!rig.input.state.showsRing)
        rig.window.makeFirstResponder(rig.input.keyView)
        #expect(rig.input.state.showsRing)
        rig.window.makeFirstResponder(nil)
        #expect(!rig.input.state.showsRing)
    }

    @Test func aDisabledInputRefusesFocus() {
        let rig = rig(enabled: false)
        rig.window.makeFirstResponder(rig.input.keyView)
        #expect(!(rig.window.firstResponder is NSText))
        #expect(rig.window.firstResponder !== rig.input.keyView)
        #expect(!rig.input.state.showsRing)
        #expect(!rig.input.state.isFocused)
    }

    @Test func theLabelIsSpoken() {
        let rig = rig(label: "Occupation")
        #expect(rig.input.keyView.accessibilityLabel() == "Occupation")
    }
}
