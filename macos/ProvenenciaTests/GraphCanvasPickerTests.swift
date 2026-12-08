import AppKit
import Testing
@testable import Provenencia

@Suite
@MainActor
struct GraphCanvasPickerTests {
    private let properties = [
        PVComboBoxOption(value: "occupation", label: "Occupation"),
        PVComboBoxOption(value: "residence", label: "Residence"),
        PVComboBoxOption(value: "religion", label: "Religion"),
    ]

    private var many: [PVComboBoxOption] {
        (1...300).map { PVComboBoxOption(value: "item-\($0)", label: "Item \($0)") }
    }

    private let down = PVPopupListHighlight.Move(selector: #selector(NSResponder.moveDown(_:)))!
    private let up = PVPopupListHighlight.Move(selector: #selector(NSResponder.moveUp(_:)))!
    private let home = PVPopupListHighlight.Move(selector: #selector(NSResponder.scrollToBeginningOfDocument(_:)))!

    private func labels(_ state: GraphCanvasPickerState, _ options: [PVComboBoxOption]) -> [String] {
        state.visibleOptions(options).map(\.label)
    }

    // MARK: State

    @Test func typingLandsOnTheFirstMatch() {
        var state = GraphCanvasPickerState()
        state.type("re", options: properties)
        #expect(state.isOpen)
        #expect(labels(state, properties) == ["Residence", "Religion"])
        #expect(state.highlight.index == 0)
        #expect(state.firstVisibleRow == 0)

        state.type("zzz", options: properties)
        #expect(state.isOpen)
        #expect(labels(state, properties).isEmpty)
        let r1 = state.pick(row: nil, options: properties)
        #expect(r1 == nil)
        #expect(state.speech(options: properties, emptyLine: "none")?.emptyLine == "none")
    }

    @Test func blankQueryCloses() {
        var state = GraphCanvasPickerState()
        let r2 = state.pick(row: nil, options: properties)
        #expect(r2 == nil)
        state.type("re", options: properties)
        state.type("r", options: properties)
        state.type("", options: properties)
        #expect(!state.isOpen)
        state.type(" ", options: properties)
        #expect(!state.isOpen)
        #expect(state.highlight.index == -1)
    }

    @Test func downOnAClosedListOpensIt() {
        var state = GraphCanvasPickerState()
        let r3 = state.move(down, options: properties)
        #expect(r3)
        #expect(state.isOpen)
        #expect(labels(state, properties).count == 3)
        #expect(state.highlight.index == 0)
        let r4 = state.move(down, options: properties)
        #expect(r4)
        let r5 = state.move(down, options: properties)
        #expect(r5)
        #expect(state.highlight.index == 2)

        var closed = GraphCanvasPickerState()
        let r6 = closed.move(up, options: properties)
        #expect(r6)
        #expect(closed.isOpen)
        #expect(closed.highlight.index == 0)
    }

    @Test func homeOnAClosedListIsNotTaken() {
        var state = GraphCanvasPickerState()
        let r7 = state.move(home, options: properties)
        #expect(!r7)
        #expect(!state.isOpen)
        let commandDown = PVPopupListHighlight.Move(selector: #selector(NSResponder.moveToEndOfDocument(_:)))!
        let r8 = state.move(commandDown, options: properties)
        #expect(!r8)
        #expect(!state.isOpen)
    }

    @Test func movesClampAndSkipDisabled() {
        let options = [
            PVComboBoxOption(value: "a", label: "Aa", isDisabled: true),
            PVComboBoxOption(value: "b", label: "Ab"),
            PVComboBoxOption(value: "c", label: "Ac"),
        ]
        var state = GraphCanvasPickerState()
        state.type("a", options: options)
        #expect(state.highlight.index == 1)
        let r9 = state.move(up, options: options)
        #expect(r9)
        #expect(state.highlight.index == 1)
        let r10 = state.move(down, options: options)
        #expect(r10)
        let r11 = state.move(down, options: options)
        #expect(r11)
        #expect(state.highlight.index == 2)

        var allDisabled = GraphCanvasPickerState()
        let none = [PVComboBoxOption(value: "a", label: "Aa", isDisabled: true)]
        allDisabled.type("a", options: none)
        #expect(allDisabled.highlight.index == -1)
    }

    @Test func pickNeedsAHighlight() {
        var state = GraphCanvasPickerState()
        let r12 = state.move(down, options: properties)
        #expect(r12)
        _ = state.pick(row: nil, options: properties)
        var arrowed = GraphCanvasPickerState()
        arrowed.type("re", options: properties)
        arrowed.hover(row: 5, options: properties)
        #expect(arrowed.highlight.index == 0)

        // Open with nothing highlighted: Return picks nothing.
        var browse = GraphCanvasPickerState()
        browse.type("re", options: properties)
        browse.optionsChanged([])
        let r13 = browse.pick(row: nil, options: [])
        #expect(r13 == nil)

        // A disabled row is never picked.
        let disabled = [PVComboBoxOption(value: "a", label: "Aa", isDisabled: true)]
        var state2 = GraphCanvasPickerState()
        state2.type("a", options: disabled)
        let r14 = state2.pick(row: 0, options: disabled)
        #expect(r14 == nil)
        #expect(state2.isOpen)
    }

    @Test func pickSetsTheQuery() {
        var state = GraphCanvasPickerState()
        state.type("occ", options: properties)
        let picked = state.pick(row: nil, options: properties)
        #expect(picked?.value == "occupation")
        #expect(state.query == "Occupation")
        #expect(!state.isOpen)

        state.type("re", options: properties)
        let r15 = state.pick(row: 1, options: properties)
        #expect(r15?.label == "Religion")
        #expect(state.query == "Religion")
    }

    @Test func escapeClearsThenCancels() {
        var state = GraphCanvasPickerState()
        state.type("re", options: properties)
        let r16 = state.escape()
        #expect(!r16)
        #expect(state.query.isEmpty)
        #expect(!state.isOpen)
        let r17 = state.escape()
        #expect(r17)

        // Text with the list closed (set by the host) clears first too.
        state.setQuery("Occupation")
        let r18 = state.escape()
        #expect(!r18)
        #expect(state.query.isEmpty)
    }

    @Test func setQueryClosesAndNeverOpens() {
        var state = GraphCanvasPickerState()
        state.type("re", options: properties)
        state.setQuery("Residence")
        #expect(!state.isOpen)
        #expect(state.query == "Residence")
    }

    @Test func newOptionsReland() {
        var state = GraphCanvasPickerState()
        state.type("re", options: properties)
        _ = state.move(down, options: properties)
        #expect(state.highlight.index == 1)
        let replaced = [PVComboBoxOption(value: "x", label: "Relation"), PVComboBoxOption(value: "y", label: "Region")]
        state.optionsChanged(replaced)
        #expect(state.isOpen)
        #expect(state.highlight.index == 0)
        #expect(state.firstVisibleRow == 0)

        var closed = GraphCanvasPickerState()
        closed.optionsChanged(replaced)
        #expect(!closed.isOpen)
    }

    @Test func hoverAndScroll() {
        let options = many
        var state = GraphCanvasPickerState()
        state.type("item", options: options)
        state.hover(row: 3, options: options)
        #expect(state.highlight.index == 3)

        state.scroll(by: 5, options: options)
        #expect(state.firstVisibleRow == 5)
        #expect(state.highlight.index == 3)
        state.scroll(by: -50, options: options)
        #expect(state.firstVisibleRow == 0)
        state.scroll(by: 1_000, options: options)
        #expect(state.firstVisibleRow == 300 - GraphCanvasPickerListLayout.maxVisibleRows)
    }

    @Test func firstVisibleFollowsTheHighlight() {
        let max = GraphCanvasPickerListLayout.maxVisibleRows
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 7, current: 0, rowCount: 300) == 0)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 8, current: 0, rowCount: 300) == 1)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 2, current: 5, rowCount: 300) == 2)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: -1, current: 5, rowCount: 300) == 5)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 299, current: 0, rowCount: 300) == 300 - max)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 2, current: 4, rowCount: 3) == 0)

        let options = many
        var state = GraphCanvasPickerState()
        state.type("item", options: options)
        for _ in 0..<max { _ = state.move(down, options: options) }
        #expect(state.highlight.index == max)
        #expect(state.firstVisibleRow == 1)
    }

    // MARK: Layout and speech

    @Test func listLayoutCapsAtEightRows() {
        let font = PVFont.nsBody(size: 13)
        let three = GraphCanvasPickerListLayout(width: 200, font: font, rowCount: 3)
        #expect(three.size.height == 3 * three.rowHeight + 8)
        #expect(three.size.width == 200)
        #expect(GraphCanvasPickerListLayout(width: 200, font: font, rowCount: 300).size.height == 8 * three.rowHeight + 8)
        #expect(GraphCanvasPickerListLayout(width: 200, font: font, rowCount: 0).size.height == three.rowHeight + 8)

        #expect(three.slot(at: CGPoint(x: 10, y: 2)) == nil)
        #expect(three.slot(at: CGPoint(x: 10, y: three.rowRect(slot: 1).midY)) == 1)
        #expect(three.slot(at: CGPoint(x: 10, y: three.rowRect(slot: 2).maxY + 1)) == nil)
        #expect(three.textRect(slot: 0) == three.rowRect(slot: 0).insetBy(dx: 8, dy: 4))
    }

    @Test func markRectCoversTheMatch() {
        let font = PVFont.nsBody(size: 13)
        let text = CGRect(x: 8, y: 4, width: 200, height: 18)
        let mark = GraphCanvasPickerListLayout.markRect(label: "Residence", query: "sid", font: font, in: text)
        #expect(mark?.minX == text.minX + PVTextMetrics.textWidth("Re", font: font))
        #expect(mark?.width == PVTextMetrics.textWidth("sid", font: font))
        #expect(mark?.minY == text.minY)
        #expect(mark?.height == text.height)
        #expect(GraphCanvasPickerListLayout.markRect(label: "Residence", query: "zzz", font: font, in: text) == nil)
        #expect(GraphCanvasPickerListLayout.markRect(label: "Residence", query: "", font: font, in: text) == nil)

        let narrow = CGRect(x: 8, y: 4, width: 10, height: 18)
        let clipped = GraphCanvasPickerListLayout.markRect(label: "Residence", query: "idence", font: font, in: narrow)
        #expect(clipped.map { narrow.contains($0) } ?? true)
    }

    @Test func speechUsesSpokenLabels() {
        let options = [
            PVComboBoxOption(value: "a", label: "Residence", spokenLabel: "Residence, place"),
            PVComboBoxOption(value: "b", label: "Religion"),
        ]
        var state = GraphCanvasPickerState()
        #expect(state.speech(options: options, emptyLine: "none") == nil)
        state.type("re", options: options)
        let speech = state.speech(options: options, emptyLine: "none")
        #expect(speech?.highlighted?.label == "Residence, place")
        #expect(speech?.rowIDs == ["a", "b"])
        #expect(speech?.emptyLine == nil)
    }
}
