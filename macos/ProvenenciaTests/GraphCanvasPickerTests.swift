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

    /// What the picker's view keeps: the options the state's query matches.
    private func matches(_ state: GraphCanvasPickerState, _ options: [PVComboBoxOption]) -> [PVComboBoxOption] {
        PVComboBoxMatch.filter(options, query: state.query)
    }

    private func labels(_ state: GraphCanvasPickerState, _ options: [PVComboBoxOption]) -> [String] {
        matches(state, options).map(\.label)
    }

    private func type(_ state: inout GraphCanvasPickerState, _ text: String, _ options: [PVComboBoxOption]) {
        state.type(text, matches: PVComboBoxMatch.filter(options, query: text))
    }

    private func move(
        _ state: inout GraphCanvasPickerState, _ move: PVPopupListHighlight.Move,
        _ options: [PVComboBoxOption], shownRows: Int = GraphCanvasPickerListLayout.maxVisibleRows
    ) -> Bool {
        state.move(move, matches: matches(state, options), shownRows: shownRows)
    }

    private func pick(
        _ state: inout GraphCanvasPickerState, row: Int?, _ options: [PVComboBoxOption]
    ) -> PVComboBoxOption? {
        state.pick(row: row, matches: matches(state, options))
    }

    // MARK: State

    @Test func typingLandsOnTheFirstMatch() {
        var state = GraphCanvasPickerState()
        type(&state, "re", properties)
        #expect(state.isOpen)
        #expect(labels(state, properties) == ["Residence", "Religion"])
        #expect(state.highlight.index == 0)
        #expect(state.firstVisibleRow == 0)

        type(&state, "zzz", properties)
        #expect(state.isOpen)
        #expect(labels(state, properties).isEmpty)
        let r1 = pick(&state, row: nil, properties)
        #expect(r1 == nil)
        #expect(state.speech(matches: [], emptyLine: "none")?.emptyLine == "none")
    }

    @Test func blankQueryCloses() {
        var state = GraphCanvasPickerState()
        let r2 = pick(&state, row: nil, properties)
        #expect(r2 == nil)
        type(&state, "re", properties)
        type(&state, "r", properties)
        type(&state, "", properties)
        #expect(!state.isOpen)
        type(&state, " ", properties)
        #expect(!state.isOpen)
        #expect(state.highlight.index == -1)
    }

    @Test func trimmedQueryDropsOuterWhitespace() {
        var state = GraphCanvasPickerState()
        type(&state, "  re ", properties)
        #expect(state.trimmedQuery == "re")
        #expect(state.query == "  re ")
    }

    @Test func downOnAClosedListOpensIt() {
        var state = GraphCanvasPickerState()
        let r3 = move(&state, down, properties)
        #expect(r3)
        #expect(state.isOpen)
        #expect(labels(state, properties).count == 3)
        #expect(state.highlight.index == 0)
        let r4 = move(&state, down, properties)
        #expect(r4)
        let r5 = move(&state, down, properties)
        #expect(r5)
        #expect(state.highlight.index == 2)

        var closed = GraphCanvasPickerState()
        let r6 = move(&closed, up, properties)
        #expect(r6)
        #expect(closed.isOpen)
        #expect(closed.highlight.index == 0)
    }

    @Test func homeOnAClosedListIsNotTaken() {
        var state = GraphCanvasPickerState()
        let r7 = move(&state, home, properties)
        #expect(!r7)
        #expect(!state.isOpen)
        let commandDown = PVPopupListHighlight.Move(selector: #selector(NSResponder.moveToEndOfDocument(_:)))!
        let r8 = move(&state, commandDown, properties)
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
        type(&state, "a", options)
        #expect(state.highlight.index == 1)
        let r9 = move(&state, up, options)
        #expect(r9)
        #expect(state.highlight.index == 1)
        let r10 = move(&state, down, options)
        #expect(r10)
        let r11 = move(&state, down, options)
        #expect(r11)
        #expect(state.highlight.index == 2)

        var allDisabled = GraphCanvasPickerState()
        let none = [PVComboBoxOption(value: "a", label: "Aa", isDisabled: true)]
        type(&allDisabled, "a", none)
        #expect(allDisabled.highlight.index == -1)
    }

    @Test func pickNeedsAHighlight() {
        // Typing lands on the first match, and Return takes it.
        var typed = GraphCanvasPickerState()
        type(&typed, "re", properties)
        let r12 = pick(&typed, row: nil, properties)
        #expect(r12?.value == "residence")

        // The pointer over a row past the matches changes nothing.
        var hovered = GraphCanvasPickerState()
        type(&hovered, "re", properties)
        hovered.hover(row: 5, matches: matches(hovered, properties))
        #expect(hovered.highlight.index == 0)

        // Open with every option disabled: nothing is highlighted, so Return picks nothing.
        let disabled = [PVComboBoxOption(value: "a", label: "Aa", isDisabled: true)]
        var browse = GraphCanvasPickerState()
        type(&browse, "a", disabled)
        #expect(browse.highlight.index == -1)
        let r13 = pick(&browse, row: nil, disabled)
        #expect(r13 == nil)

        // A disabled row is never picked, even by index.
        let r14 = pick(&browse, row: 0, disabled)
        #expect(r14 == nil)
        #expect(browse.isOpen)
    }

    @Test func pickSetsTheQuery() {
        var state = GraphCanvasPickerState()
        type(&state, "occ", properties)
        let picked = pick(&state, row: nil, properties)
        #expect(picked?.value == "occupation")
        #expect(state.query == "Occupation")
        #expect(!state.isOpen)

        type(&state, "re", properties)
        let r15 = pick(&state, row: 1, properties)
        #expect(r15?.label == "Religion")
        #expect(state.query == "Religion")
    }

    @Test func escapeClearsThenCancels() {
        var state = GraphCanvasPickerState()
        type(&state, "re", properties)
        let e1 = state.escape()
        #expect(!e1)
        #expect(state.query.isEmpty)
        #expect(!state.isOpen)
        let e2 = state.escape()
        #expect(e2)

        // Text with the list closed (set by the host) clears first too.
        state.setQuery("Occupation")
        let e3 = state.escape()
        #expect(!e3)
        #expect(state.query.isEmpty)
    }

    @Test func setQueryClosesAndNeverOpens() {
        var state = GraphCanvasPickerState()
        type(&state, "re", properties)
        state.setQuery("Residence")
        #expect(!state.isOpen)
        #expect(state.query == "Residence")
    }

    @Test func newOptionsReland() {
        var state = GraphCanvasPickerState()
        type(&state, "re", properties)
        let r16 = move(&state, down, properties)
        #expect(r16)
        #expect(state.highlight.index == 1)
        let replaced = [PVComboBoxOption(value: "x", label: "Relation"), PVComboBoxOption(value: "y", label: "Region")]
        state.optionsChanged(matches: PVComboBoxMatch.filter(replaced, query: "re"))
        #expect(state.isOpen)
        #expect(state.highlight.index == 0)
        #expect(state.firstVisibleRow == 0)

        var closed = GraphCanvasPickerState()
        closed.optionsChanged(matches: replaced)
        #expect(!closed.isOpen)
    }

    @Test func hoverAndScroll() {
        let options = many
        let eight = GraphCanvasPickerListLayout.maxVisibleRows
        var state = GraphCanvasPickerState()
        type(&state, "item", options)
        state.hover(row: 3, matches: matches(state, options))
        #expect(state.highlight.index == 3)

        state.scroll(by: 5, matchCount: 300, shownRows: eight)
        #expect(state.firstVisibleRow == 5)
        #expect(state.highlight.index == 3)
        state.scroll(by: -50, matchCount: 300, shownRows: eight)
        #expect(state.firstVisibleRow == 0)
        state.scroll(by: 1_000, matchCount: 300, shownRows: eight)
        #expect(state.firstVisibleRow == 300 - eight)
    }

    @Test func aShortenedListScrollsByTheRowsShown() {
        let options = many
        var state = GraphCanvasPickerState()
        type(&state, "item", options)
        // The list shows 4 rows: ↓ to the fifth row (index 4) scrolls the first row in view to 1...
        for _ in 0..<4 { _ = move(&state, down, options, shownRows: 4) }
        #expect(state.highlight.index == 4)
        #expect(state.firstVisibleRow == 1)
        // ...and on to row 5 (index 5): the row is in view only once the list starts at 2.
        _ = move(&state, down, options, shownRows: 4)
        #expect(state.firstVisibleRow == 2)

        state.scroll(by: 1_000, matchCount: 300, shownRows: 4)
        #expect(state.firstVisibleRow == 296)
    }

    @Test func firstVisibleFollowsTheHighlight() {
        let max = GraphCanvasPickerListLayout.maxVisibleRows
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 7, current: 0, rowCount: 300) == 0)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 8, current: 0, rowCount: 300) == 1)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 2, current: 5, rowCount: 300) == 2)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: -1, current: 5, rowCount: 300) == 5)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 299, current: 0, rowCount: 300) == 300 - max)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 2, current: 4, rowCount: 3) == 0)
        #expect(GraphCanvasPickerListLayout.firstVisible(showing: 4, current: 0, rowCount: 300, shownRows: 4) == 1)

        let options = many
        var state = GraphCanvasPickerState()
        type(&state, "item", options)
        for _ in 0..<max { _ = move(&state, down, options) }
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
        #expect(state.speech(matches: options, emptyLine: "none") == nil)
        type(&state, "re", options)
        let speech = state.speech(matches: matches(state, options), emptyLine: "none")
        #expect(speech?.highlighted?.label == "Residence, place")
        #expect(speech?.rowIDs == ["a", "b"])
        #expect(speech?.emptyLine == nil)
    }
}
