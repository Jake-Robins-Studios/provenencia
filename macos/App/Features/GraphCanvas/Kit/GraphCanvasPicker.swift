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
    /// The first of the rows in view, an index into the matches.
    private(set) var firstVisibleRow = 0

    /// The typed text without its outer whitespace; what the list marks and the empty line quotes.
    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The researcher typed `text`: the list opens on the first of `matches` (the options `text`
    /// matches), or closes when it is blank.
    mutating func type(_ text: String, matches: [PVComboBoxOption]) {
        query = text
        guard !trimmedQuery.isEmpty else {
            close()
            return
        }
        isOpen = true
        land(matches: matches)
    }

    /// The host set the text: it closes the list and never opens it.
    mutating func setQuery(_ text: String) {
        query = text
        close()
    }

    /// The host replaced the options: an open list lands again on the new `matches`.
    mutating func optionsChanged(matches: [PVComboBoxOption]) {
        guard isOpen else { return }
        land(matches: matches)
    }

    /// A move key, with `matches` the options the query matches and `shownRows` the rows the list
    /// paints. Closed, only ↑ and ↓ take it, and open the list on its first enabled row; open,
    /// every move key moves the highlight and keeps it in view. True when taken.
    mutating func move(_ move: PVPopupListHighlight.Move, matches: [PVComboBoxOption], shownRows: Int) -> Bool {
        guard isOpen else {
            guard !move.command, move.key == .upArrow || move.key == .downArrow else { return false }
            isOpen = true
            land(matches: matches)
            return true
        }
        highlight.move(move, count: matches.count, isDisabled: { matches[$0].isDisabled })
        firstVisibleRow = GraphCanvasPickerListLayout.firstVisible(
            showing: highlight.index, current: firstVisibleRow, rowCount: matches.count, shownRows: shownRows
        )
        return true
    }

    /// The pointer is over `row` (an index into `matches`).
    mutating func hover(row: Int, matches: [PVComboBoxOption]) {
        guard isOpen else { return }
        highlight.hover(at: row, count: matches.count, isDisabled: { matches[$0].isDisabled })
    }

    /// The wheel moved the list by `rows`; the highlight stays where it is.
    mutating func scroll(by rows: Int, matchCount: Int, shownRows: Int) {
        guard isOpen else { return }
        firstVisibleRow = min(max(firstVisibleRow + rows, 0), max(0, matchCount - shownRows))
    }

    /// Picks `row` (an index into `matches`) or, with nil, the highlighted row. The picked
    /// option's label becomes the text and the list closes; the `pinned` option is an action, not a
    /// value, so the typed text stays. Nil when closed, with no row, or on a disabled row.
    mutating func pick(row: Int?, matches: [PVComboBoxOption], pinned: PVComboBoxOption? = nil) -> PVComboBoxOption? {
        guard isOpen else { return nil }
        guard let index = row ?? highlight.current(count: matches.count),
              matches.indices.contains(index), !matches[index].isDisabled
        else { return nil }
        let option = matches[index]
        if option != pinned { query = option.label }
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
    func speech(matches: [PVComboBoxOption], emptyLine: String) -> PVPopupListSpeech? {
        guard isOpen else { return nil }
        return PVPopupListSpeech(
            rows: matches, highlight: highlight,
            emptyLine: matches.isEmpty ? emptyLine : nil, label: \.spokenLabel
        )
    }

    /// An open list always lands: on the first enabled row, with the first row in view.
    private mutating func land(matches: [PVComboBoxOption]) {
        firstVisibleRow = 0
        highlight.land(count: matches.count, isDisabled: { matches[$0].isDisabled })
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
    let shownRows: Int

    /// The height of a full list: the most rows it shows.
    static func maxHeight(font: NSFont) -> CGFloat {
        GraphCanvasPickerListLayout(width: 0, font: font, rowCount: maxVisibleRows).size.height
    }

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
    /// view or none, else the least move that shows it, within the list. `shownRows` is how many
    /// rows the list paints, fewer than ``maxVisibleRows`` where the screen has no room.
    static func firstVisible(showing row: Int, current: Int, rowCount: Int, shownRows: Int = maxVisibleRows) -> Int {
        let last = max(0, rowCount - shownRows)
        var first = current
        if row >= 0 {
            if row < current {
                first = row
            } else if row >= current + shownRows {
                first = row - (shownRows - 1)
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
