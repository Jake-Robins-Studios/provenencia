import AppKit

/// What a canvas type-ahead picker holds between keystrokes: the typed text, whether its
/// list is open, the highlighted row and the first row in view. It is pure: the options come
/// from the host on each call, the view paints it and the host reads what was picked.
///
/// The rules are the `PV*` popup lists' (``PVComboBoxMatch/filter(_:query:)``, one
/// ``PVPopupListHighlight``, ``PVPopupListSpeech``) with the picker's own key flow: the list
/// opens on typing or on ↑ and ↓, and Escape clears and closes before it cancels.
struct GraphCanvasPickerState: Equatable {
    private(set) var query = ""
    private(set) var isOpen = false
    private(set) var highlight = PVPopupListHighlight()
    /// The first of the rows in view, an index into ``visibleOptions(_:)``.
    private(set) var firstVisibleRow = 0

    /// The options the typed text matches, in the caller's order inside each match band; all of
    /// them while the text is blank.
    func visibleOptions(_ options: [PVComboBoxOption]) -> [PVComboBoxOption] {
        PVComboBoxMatch.filter(options, query: query)
    }

    /// The researcher typed `text`: the list opens on the first match, or closes when it is blank.
    mutating func type(_ text: String, options: [PVComboBoxOption]) {
        query = text
        guard !Self.isBlank(text) else {
            close()
            return
        }
        isOpen = true
        land(options: options, hasQuery: true)
    }

    /// The host set the text: it closes the list and never opens it.
    mutating func setQuery(_ text: String) {
        query = text
        close()
    }

    /// The host replaced the options: an open list lands again on the new matches.
    mutating func optionsChanged(_ options: [PVComboBoxOption]) {
        guard isOpen else { return }
        land(options: options, hasQuery: !Self.isBlank(query))
    }

    /// A move key. Closed, only ↑ and ↓ take it, and open the list on its first enabled row;
    /// open, every move key moves the highlight and keeps it in view. True when taken.
    mutating func move(_ move: PVPopupListHighlight.Move, options: [PVComboBoxOption]) -> Bool {
        let visible = visibleOptions(options)
        guard isOpen else {
            guard !move.command, move.key == .upArrow || move.key == .downArrow else { return false }
            isOpen = true
            highlight.land(count: visible.count, isDisabled: { visible[$0].isDisabled })
            firstVisibleRow = 0
            return true
        }
        highlight.move(move, count: visible.count, isDisabled: { visible[$0].isDisabled })
        followHighlight(count: visible.count)
        return true
    }

    /// The pointer is over `row` (an index into the visible options).
    mutating func hover(row: Int, options: [PVComboBoxOption]) {
        guard isOpen else { return }
        let visible = visibleOptions(options)
        highlight.hover(at: row, count: visible.count, isDisabled: { visible[$0].isDisabled })
    }

    /// The wheel moved the list by `rows`; the highlight stays where it is.
    mutating func scroll(by rows: Int, options: [PVComboBoxOption]) {
        guard isOpen else { return }
        let count = visibleOptions(options).count
        firstVisibleRow = min(max(firstVisibleRow + rows, 0), Self.lastFirstVisible(count: count))
    }

    /// Picks `row` (an index into the visible options) or, with nil, the highlighted row. The
    /// picked option's label becomes the text and the list closes. Nil when closed, with no row,
    /// or on a disabled row.
    mutating func pick(row: Int?, options: [PVComboBoxOption]) -> PVComboBoxOption? {
        guard isOpen else { return nil }
        let visible = visibleOptions(options)
        guard let index = row ?? highlight.current(count: visible.count),
              visible.indices.contains(index), !visible[index].isDisabled
        else { return nil }
        let option = visible[index]
        query = option.label
        close()
        return option
    }

    /// Escape: clears the text and closes an open list or typed text, and says nothing; with
    /// both already empty it is the host's cancel. True when the host should hear `.cancel`.
    mutating func escape() -> Bool {
        guard isOpen || !query.isEmpty else { return true }
        query = ""
        close()
        return false
    }

    mutating func close() {
        isOpen = false
        highlight.clear()
        firstVisibleRow = 0
    }

    /// What the open list shows, for VoiceOver; nil while closed.
    func speech(options: [PVComboBoxOption], emptyLine: String) -> PVPopupListSpeech? {
        guard isOpen else { return nil }
        let visible = visibleOptions(options)
        return PVPopupListSpeech(
            rows: visible, highlight: highlight,
            emptyLine: visible.isEmpty ? emptyLine : nil, label: \.spokenLabel
        )
    }

    private mutating func land(options: [PVComboBoxOption], hasQuery: Bool) {
        let visible = visibleOptions(options)
        firstVisibleRow = 0
        if hasQuery {
            highlight.reset(hasQuery: true, count: visible.count, isDisabled: { visible[$0].isDisabled })
        } else {
            highlight.land(count: visible.count, isDisabled: { visible[$0].isDisabled })
        }
    }

    private mutating func followHighlight(count: Int) {
        firstVisibleRow = GraphCanvasPickerListLayout.firstVisible(
            showing: highlight.index, current: firstVisibleRow, rowCount: count
        )
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func lastFirstVisible(count: Int) -> Int {
        max(0, count - GraphCanvasPickerListLayout.maxVisibleRows)
    }
}

/// Where a picker's floating list puts its rows, from its width, font and how many options
/// match. At most ``maxVisibleRows`` show; the list view paints and hit-tests from this, and
/// tests read it without a view.
struct GraphCanvasPickerListLayout: Equatable {
    static let maxVisibleRows = 8
    /// Air above the first row and below the last, inside the list's border.
    static let paddingY: CGFloat = 4
    static let rowPaddingX: CGFloat = 8
    static let rowPaddingY: CGFloat = 4

    let size: CGSize
    let rowHeight: CGFloat
    /// The rows shown: the match count up to eight, and one for the empty line.
    private let shownRows: Int

    /// `rowCount` is how many options match; 0 is one line for the empty line.
    init(width: CGFloat, font: NSFont, rowCount: Int) {
        rowHeight = ceil(PVTextMetrics.fontLineHeight(font) + 2 * Self.rowPaddingY)
        shownRows = max(1, min(rowCount, Self.maxVisibleRows))
        size = CGSize(width: width, height: CGFloat(shownRows) * rowHeight + 2 * Self.paddingY)
    }

    /// The whole row `slot` (0 is the top of the list), from edge to edge.
    func rowRect(slot: Int) -> CGRect {
        CGRect(x: 0, y: Self.paddingY + CGFloat(slot) * rowHeight, width: size.width, height: rowHeight)
    }

    /// Where the row's label sits.
    func textRect(slot: Int) -> CGRect {
        rowRect(slot: slot).insetBy(dx: Self.rowPaddingX, dy: Self.rowPaddingY)
    }

    /// The slot under `point`, or nil outside the rows.
    func slot(at point: CGPoint) -> Int? {
        let slot = Int(floor((point.y - Self.paddingY) / rowHeight))
        guard point.x >= 0, point.x < size.width, point.y >= Self.paddingY,
              (0..<shownRows).contains(slot)
        else { return nil }
        return slot
    }

    /// The first row in view after `row` becomes the highlighted one: `current` while `row` is in
    /// view or none, else the least move that shows it, within the list.
    static func firstVisible(showing row: Int, current: Int, rowCount: Int) -> Int {
        let last = max(0, rowCount - maxVisibleRows)
        var first = current
        if row >= 0 {
            if row < current {
                first = row
            } else if row >= current + maxVisibleRows {
                first = row - (maxVisibleRows - 1)
            }
        }
        return min(max(first, 0), last)
    }

    /// The span of `label` the typed `query` matches, as a rect inside `text`, or nil. It is the
    /// span ``PVComboBoxHighlight`` marks, measured in `font` and clipped to `text`.
    static func markRect(label: String, query: String, font: NSFont, in text: CGRect) -> CGRect? {
        guard let range = TextMatch.range(of: TextMatch.Query(query), in: label) else { return nil }
        let before = PVTextMetrics.textWidth(String(label[..<range.lowerBound]), font: font)
        let width = PVTextMetrics.textWidth(String(label[range]), font: font)
        let mark = CGRect(x: text.minX + before, y: text.minY, width: width, height: text.height)
        let clipped = mark.intersection(text)
        return clipped.isNull ? nil : clipped
    }
}
