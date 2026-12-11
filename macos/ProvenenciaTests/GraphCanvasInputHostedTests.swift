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
        var commands: [GraphCanvasControlCommand] = []
    }

    private final class ChangeLog {
        var texts: [String] = []
    }

    private func rig(label: String = "Line", enabled: Bool = true) -> Rig {
        let input = makeCanvasInput(label: label)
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

        pressKey(.return, in: rig.window)
        #expect(rig.commands.commands == [.submit])
        #expect(rig.input.text == "ab")
        #expect(rig.input.state.isFocused)

        pressKey(.escape, in: rig.window)
        #expect(rig.commands.commands == [.submit, .cancel])
    }

    /// The AppKit twin of `pvNoSystemSuggestions()`: no AutoFill content type, and no correction,
    /// replacement, completion or prediction in the field editor once the field has the cursor.
    @Test func theFieldAsksForNoSystemSuggestions() throws {
        let rig = rig()
        rig.window.makeFirstResponder(rig.input.keyView)
        let field = try #require(rig.input.keyView as? NSTextField)
        #expect(field.contentType == nil)
        #expect(!field.isAutomaticTextCompletionEnabled)
        let editor = try #require(field.currentEditor() as? NSTextView)
        #expect(!editor.isAutomaticSpellingCorrectionEnabled)
        #expect(!editor.isAutomaticTextReplacementEnabled)
        #expect(!editor.isAutomaticTextCompletionEnabled)
        #expect(editor.inlinePredictionType == .no)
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

    @Test func arrowsGoToOnOtherCommand() {
        let rig = rig()
        rig.window.makeFirstResponder(rig.input.keyView)
        typeText("ab", in: rig.window)
        var heard: [Selector] = []
        rig.input.onOtherCommand = { heard.append($0); return true }
        pressKey(.down, in: rig.window)
        #expect(heard == [#selector(NSResponder.moveDown(_:))])
        #expect(rig.input.text == "ab")

        // Not taken: the field editor moves the caret as before.
        rig.input.onOtherCommand = { _ in false }
        pressKey(.left, in: rig.window)
        let editor = rig.window.firstResponder as? NSTextView
        #expect(editor?.selectedRange.location == 1)
    }

    @Test func focusChangesAreReported() {
        let rig = rig()
        var changes: [Bool] = []
        rig.input.onFocusChange = { changes.append($0) }
        rig.window.makeFirstResponder(rig.input.keyView)
        rig.window.makeFirstResponder(nil)
        #expect(changes == [true, false])
    }

    @Test func theLabelIsSpoken() {
        let rig = rig(label: "Occupation")
        #expect(rig.input.keyView.accessibilityLabel() == "Occupation")
    }
}
