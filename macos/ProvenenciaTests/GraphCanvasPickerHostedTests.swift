import AppKit
import Testing
@testable import Provenencia

/// Serialized: the popup watcher's event monitor is app-wide, so a click one test sends through
/// `NSApp` reaches another test's open list.
@Suite(.serialized, .hostedWindows)
@MainActor
struct GraphCanvasPickerHostedTests {
    private final class Log {
        var picks: [String] = []
        var commands: [GraphCanvasControlCommand] = []
    }

    private let font = PVFont.nsBody(size: 13)

    private let properties = [
        PVComboBoxOption(value: "occupation", label: "Occupation"),
        PVComboBoxOption(value: "residence", label: "Residence"),
        PVComboBoxOption(value: "religion", label: "Religion"),
    ]

    private func rig() -> (picker: GraphCanvasPickerView, window: NSWindow, log: Log) {
        let (picker, window) = makeCanvasPicker(options: properties)
        let log = Log()
        picker.onPick = { option, _ in log.picks.append(option.value) }
        picker.onCommand = { log.commands.append($0) }
        window.makeFirstResponder(picker.keyView)
        return (picker, window, log)
    }

    private func fieldText(_ picker: GraphCanvasPickerView) -> String? {
        (picker.keyView as? NSTextField)?.stringValue
    }

    @Test func typeAndReturnPicks() {
        let rig = rig()
        typeText("occ", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)

        pressKey(.return, in: rig.window)
        #expect(rig.log.picks == ["occupation"])
        #expect(fieldText(rig.picker) == "Occupation")
        #expect(rig.picker.text == "Occupation")
        #expect(rig.picker.listFrameOnScreen == nil)
    }

    @Test func nothingTypedShowsNoList() {
        let rig = rig()
        #expect(rig.picker.listFrameOnScreen == nil)
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks.isEmpty)
        #expect(rig.picker.listFrameOnScreen == nil)

        typeText("zzz ", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)
        #expect(rig.picker.listView.shownEmptyLine == "none: zzz")
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks.isEmpty)
    }

    @Test func arrowOpensTheList() {
        let rig = rig()
        pressKey(.down, in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)
        #expect(rig.picker.state.highlight.index == 0)
        pressKey(.down, in: rig.window)
        pressKey(.down, in: rig.window)
        #expect(rig.picker.state.highlight.index == 2)
        pressKey(.up, in: rig.window)
        pressKey(.up, in: rig.window)
        pressKey(.up, in: rig.window)
        #expect(rig.picker.state.highlight.index == 0)

        pressKey(.return, in: rig.window)
        #expect(rig.log.picks == ["occupation"])
    }

    @Test func escapeClearsThenCancels() {
        let rig = rig()
        typeText("re", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)

        pressKey(.escape, in: rig.window)
        #expect(rig.picker.text.isEmpty)
        #expect(fieldText(rig.picker) == "")
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(rig.log.commands.isEmpty)
        #expect(rig.log.picks.isEmpty)

        pressKey(.escape, in: rig.window)
        #expect(rig.log.commands == [.cancel])
    }

    @Test func focusLossCloses() {
        let rig = rig()
        typeText("re", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)
        rig.window.makeFirstResponder(nil)
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(rig.picker.text == "re")
    }

    @Test func resignKeyCloses() async {
        let rig = rig()
        typeText("re", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)
        await mainQueueTurn()
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: rig.window)
        await mainQueueTurn()
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(rig.picker.text == "re")
    }

    /// A left click at a point of the window outside the field and the list.
    private func clickOutside(in window: NSWindow) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let click = NSEvent.mouseEvent(
                with: type, location: CGPoint(x: 280, y: 90), modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                clickCount: 1, pressure: 1
            )!
            NSApp.sendEvent(click)
        }
    }

    @Test func clickOutsideCloses() async {
        let rig = rig()
        typeText("re", in: rig.window)
        #expect(rig.picker.listFrameOnScreen != nil)
        await mainQueueTurn()
        clickOutside(in: rig.window)
        await mainQueueTurn()
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(rig.picker.text == "re")
        // The watcher closed it, not a loss of focus.
        #expect(rig.window.firstResponder is NSText)
    }

    /// A button held as the list opens is the opening press: its release keeps the list open, and
    /// the next outside click closes it. The test sets the held buttons; the Mac's mouse is not read.
    @Test func aButtonHeldAtOpenIsTheOpeningPress() async throws {
        let rig = rig()
        let watcher = try #require(descendant(PVPopupWatcherView.self, in: rig.picker))
        watcher.heldMouseButtons = { 1 }
        typeText("re", in: rig.window)
        await mainQueueTurn()
        clickOutside(in: rig.window)
        await mainQueueTurn()
        #expect(rig.picker.listFrameOnScreen != nil)

        clickOutside(in: rig.window)
        await mainQueueTurn()
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(rig.picker.text == "re")
    }

    @Test func listSitsUnderTheField() throws {
        let rig = rig()
        typeText("re", in: rig.window)
        let frame = try #require(rig.picker.listFrameOnScreen)

        let chrome = GraphCanvasInputLayout(width: 240, font: font).chrome
        let chromeOnScreen = rig.window.convertToScreen(rig.picker.convert(chrome, to: nil))
        let layout = GraphCanvasPickerListLayout(width: chrome.width, font: font, rowCount: 2)
        let screen = try #require(rig.window.screen ?? NSScreen.main)
        let expected = PVPopupListPlacement.popupFrame(
            anchor: chromeOnScreen, contentHeight: layout.size.height, visibleFrame: screen.visibleFrame
        )
        #expect(frame == expected)
        #expect(frame.width == 240 - 2 * GraphCanvasFocusRing.width)
    }

    @Test func clickingARowPicks() throws {
        let rig = rig()
        typeText("re", in: rig.window)
        let chrome = GraphCanvasInputLayout(width: 240, font: font).chrome
        let layout = GraphCanvasPickerListLayout(width: chrome.width, font: font, rowCount: 2)
        let list = rig.picker.listView
        let point = CGPoint(x: 20, y: layout.rowRect(slot: 1).midY)
        let click = try #require(NSEvent.mouseEvent(
            with: .leftMouseDown, location: list.convert(point, to: nil), modifierFlags: [], timestamp: 0,
            windowNumber: list.window?.windowNumber ?? 0, context: nil, eventNumber: 0,
            clickCount: 1, pressure: 1
        ))
        list.mouseDown(with: click)

        #expect(rig.log.picks == ["religion"])
        #expect(rig.picker.listFrameOnScreen == nil)
        #expect(fieldText(rig.picker) == "Religion")
    }

    // MARK: Pinned option and Return

    private let newTerm = PVComboBoxOption(value: "new-term", label: "New term…")

    @Test func pinnedOptionIsLastAndNeverFiltered() {
        let rig = rig()
        rig.picker.pinnedOption = newTerm
        // With matches it ends the list: the highlight reaches it after the last match.
        typeText("re", in: rig.window)
        pressKey(.down, in: rig.window)
        pressKey(.down, in: rig.window)
        #expect(rig.picker.state.highlight.index == 2)
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks == ["new-term"])

        // With none it is the only row, and Return picks it.
        let other = self.rig()
        other.picker.pinnedOption = newTerm
        typeText("zz", in: other.window)
        #expect(other.picker.listView.shownEmptyLine == nil)
        pressKey(.return, in: other.window)
        #expect(other.log.picks == ["new-term"])
    }

    /// The pinned option is an action, not a value: picking it leaves the typed query in the field.
    @Test func pickingThePinnedOptionKeepsTheTypedQuery() {
        let rig = rig()
        rig.picker.pinnedOption = newTerm
        typeText("zz", in: rig.window)
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks == ["new-term"])
        #expect(rig.picker.text == "zz")
        #expect(fieldText(rig.picker) == "zz")
        #expect(rig.picker.listFrameOnScreen == nil)
    }

    @Test func returnWithNoPickReportsSubmit() {
        let rig = rig()
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks.isEmpty)
        #expect(rig.log.commands == [.submit])
        // A pick does not also submit.
        typeText("occ", in: rig.window)
        pressKey(.return, in: rig.window)
        #expect(rig.log.picks == ["occupation"])
        #expect(rig.log.commands == [.submit])
        // The list is closed again: the next Return picks nothing and submits.
        pressKey(.return, in: rig.window)
        #expect(rig.log.commands == [.submit, .submit])
    }
}
