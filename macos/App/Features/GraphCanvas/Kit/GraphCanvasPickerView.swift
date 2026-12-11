import AppKit
import SwiftUI

/// How an option was picked: Return takes it and the host may go on to submit, Tab takes it and the
/// cursor moves on, a click on the list only fills the field.
enum GraphCanvasPickSource: Equatable {
    case submit
    case tab
    case click
}

/// A type-ahead picker for the canvas: a ``GraphCanvasInputView`` whose floating list opens
/// when something is typed (or on ↑ and ↓), filters the host's options, moves with the arrows,
/// picks with Return or a click, and clears then leaves with Escape.
///
/// The text path is the input's (IME, undo, VoiceOver). The rules are
/// ``GraphCanvasPickerState``'s; the list is a ``GraphCanvasPickerListView`` in a
/// `PVPopupWindowHost` panel framed by `PVPopupListPlacement.screenFrame`, closed by a
/// `PVPopupWatcherView` behind the field with the options `.pvPopupList` uses, and spoken through
/// `PVChangesAnnouncer`. The picker is the input's size; the list floats outside it, as wide as
/// the input's box, or as wide as ``listAnchor`` less the list style's inset on each side. Tab
/// goes to ``keyView``. A ``pinnedOption`` is the list's last row, never filtered.
final class GraphCanvasPickerView: NSView {
    private let font: NSFont
    private let listStyle: GraphCanvasPickerListStyle
    private let input: GraphCanvasInputView
    private let watcher = PVPopupWatcherView()
    private let host: PVPopupWindowHost
    private let announcer = PVChangesAnnouncer<PVPopupListSpeech>()
    private let emptyLine: (String) -> String
    private var listLayout: GraphCanvasPickerListLayout

    /// The floating list, for tests and the host's accessibility.
    let listView: GraphCanvasPickerListView

    private(set) var state = GraphCanvasPickerState()
    /// The options the state's query matches. Filtered when the options or the query change, never
    /// on a pointer event.
    private var matches: [PVComboBoxOption] = []

    /// What the picker offers, in the order the host wants ties shown.
    var options: [PVComboBoxOption] = [] {
        didSet {
            refilter(for: state.query)
            state.optionsChanged(matches: matches)
            sync()
        }
    }

    /// An option the host supplies that always ends the list, whatever the query: shown after
    /// the matches, and alone when none match. The picker is content-agnostic: the host knows
    /// what picking it means.
    var pinnedOption: PVComboBoxOption? {
        didSet {
            refilter(for: state.query)
            state.optionsChanged(matches: matches)
            sync()
        }
    }

    /// The rect, in the picker's own coordinates, the list hangs from; nil is the input's box.
    var listAnchor: (() -> CGRect)?

    /// The field's text. Setting it is the host's: it closes the list and never opens it.
    var text: String {
        get { state.query }
        set {
            refilter(for: newValue)
            state.setQuery(newValue)
            sync()
        }
    }

    /// An enabled option was picked, by Return, Tab or a click.
    var onPick: ((PVComboBoxOption, GraphCanvasPickSource) -> Void)?
    /// Called with the typed text after each edit (not when the host sets it).
    var onTextChange: ((String) -> Void)?
    /// Called with true when the field takes focus and false when it loses it.
    var onFocusChange: ((Bool) -> Void)?

    /// The field's text color; the design system's primary text unless the host sets one.
    var textColor: Color {
        get { input.textColor }
        set { input.textColor = newValue }
    }
    /// `.cancel`: Escape with nothing left to clear. `.submit`: Return when it picked nothing
    /// (the list is closed, or nothing is highlighted).
    var onCommand: ((GraphCanvasControlCommand) -> Void)?

    /// `listFont` is the list's font where it differs from the field's (a label-sized field lists in
    /// the card's field font). `emptyLine` receives the trimmed query and returns the line shown when nothing matches.
    init(
        width: CGFloat, font: NSFont, placeholder: String, accessibilityLabel: String,
        style: GraphCanvasInputStyle = .boxed, listStyle: GraphCanvasPickerListStyle = .standard,
        listFont: NSFont? = nil, emptyLine: @escaping (String) -> String
    ) {
        let layout = GraphCanvasInputLayout(width: width, font: font, style: style)
        let listFont = listFont ?? font
        self.font = listFont
        self.listStyle = listStyle
        self.emptyLine = emptyLine
        input = GraphCanvasInputView(
            layout: layout, font: font, text: "", placeholder: placeholder,
            accessibilityLabel: accessibilityLabel
        )
        listView = GraphCanvasPickerListView(font: listFont, style: listStyle)
        listLayout = GraphCanvasPickerListLayout(width: layout.chrome.width - 2 * listStyle.shell.inset, font: listFont, rowCount: 0)
        host = PVPopupWindowHost(hasShadow: listStyle.shell.hasShadow, content: listView)
        super.init(frame: CGRect(origin: .zero, size: layout.size))
        host.anchor = self
        host.onFollow = { [weak self] in self?.reframe() }
        listView.setAccessibilityLabel(accessibilityLabel)

        // The watcher fills the picker behind the input: its bounds are the anchor's.
        watcher.frame = bounds
        watcher.options = .popupList
        watcher.close = { [weak self] in
            self?.state.close()
            self?.sync()
        }
        addSubview(watcher)
        addSubview(input)
        wireInput()
        wireList()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var intrinsicContentSize: NSSize { input.layout.size }

    /// The view that takes focus and Tab.
    var keyView: NSView { input.keyView }

    /// Whether the field takes input; off, a focused field gives up focus.
    var isEnabled: Bool {
        get { input.isEnabled }
        set { input.isEnabled = newValue }
    }

    /// Closes the list, keeping the query; typing opens it again.
    func closeList() {
        guard state.isOpen else { return }
        state.close()
        sync()
    }

    /// Puts an open list back under the field after the field moved on screen.
    func reanchorList() { reframe() }

    /// The list's frame on screen while it shows, nil otherwise.
    var listFrameOnScreen: CGRect? { host.frame }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        guard newWindow == nil else { return }
        state.close()
        watcher.isPresented = false
        host.tearDown()
    }

    // MARK: Events

    private func wireInput() {
        input.onTextChange = { [weak self] text in
            guard let self else { return }
            refilter(for: text)
            state.type(text, matches: matches)
            sync()
            onTextChange?(text)
        }
        input.onOtherCommand = { [weak self] selector in
            guard let self else { return false }
            if selector == #selector(NSResponder.insertTab(_:)) { return tabPicksHighlight() }
            guard let move = PVPopupListHighlight.Move(selector: selector) else { return false }
            let taken = state.move(move, matches: matches, shownRows: listLayout.shownRows)
            if taken { sync() }
            return taken
        }
        input.onCommand = { [weak self] command in
            guard let self else { return }
            switch command {
            case .submit:
                if !pick(row: nil, source: .submit) { onCommand?(.submit) }
            case .cancel:
                let leaves = state.escape()
                refilter(for: state.query)
                sync()
                if leaves { onCommand?(.cancel) }
            }
        }
        input.onFocusChange = { [weak self] focused in
            guard let self else { return }
            onFocusChange?(focused)
            guard !focused else { return }
            state.close()
            sync()
        }
    }

    private func wireList() {
        listView.onHover = { [weak self] row in
            guard let self else { return }
            let before = state
            state.hover(row: row, matches: matches)
            if state != before { sync() }
        }
        listView.onScroll = { [weak self] rows in
            guard let self else { return }
            let before = state
            state.scroll(by: rows, matchCount: matches.count, shownRows: listLayout.shownRows)
            if state != before { sync() }
        }
        listView.onPick = { [weak self] row in _ = self?.pick(row: row, source: .click) }
    }

    /// Picks `row`, or the highlighted one with nil. False when nothing was picked.
    @discardableResult
    private func pick(row: Int?, source: GraphCanvasPickSource) -> Bool {
        guard let option = state.pick(row: row, matches: matches, pinned: pinnedOption) else { return false }
        refilter(for: state.query)
        sync()
        onPick?(option, source)
        return true
    }

    /// Tab takes the highlighted row (never the pinned action) and the cursor moves on. True when the
    /// pick took the field out of the window (the host rebuilt it and put the cursor on its next stop),
    /// so there is no Tab left to move; false hands the Tab to the key view loop.
    private func tabPicksHighlight() -> Bool {
        guard state.isOpen, let index = state.highlight.current(count: matches.count),
              matches.indices.contains(index), matches[index] != pinnedOption
        else { return false }
        guard pick(row: nil, source: .tab) else { return false }
        return input.window == nil
    }

    // MARK: Presentation

    private func refilter(for query: String) {
        matches = PVComboBoxMatch.filter(options, query: query) + (pinnedOption.map { [$0] } ?? [])
    }

    /// The list's width: the anchor's, less the style's inset on each side.
    private var listWidth: CGFloat {
        (listAnchor?().width ?? input.layout.chrome.width) - 2 * listStyle.shell.inset
    }

    /// Brings the field, the list, the watcher and the speech in line with `state`. The state's
    /// query is the field's one source: no handler writes the field's text.
    private func sync() {
        if input.text != state.query { input.text = state.query }
        let trimmed = state.trimmedQuery
        let empty = emptyLine(trimmed)
        // An open list with no rows and no empty line has nothing to show: it stays closed.
        let showsList = state.isOpen && !(matches.isEmpty && empty.isEmpty)
        if showsList {
            listLayout = GraphCanvasPickerListLayout(width: listWidth, font: font, rowCount: matches.count)
            place()
            listView.show(
                rows: matches, highlighted: state.highlight.current(count: matches.count),
                firstVisible: state.firstVisibleRow, query: trimmed,
                emptyLine: matches.isEmpty ? empty : nil, layout: listLayout
            )
        } else {
            host.hide()
        }
        watcher.isPresented = showsList
        announcer.change(
            to: showsList ? state.speech(matches: matches, emptyLine: empty) : nil, isSame: { $0 == $1 },
            suppressed: false, priority: .medium, utterance: PVPopupListSpeech.utterance
        )
    }

    /// Frames the open list under the input's box, and rebuilds the layout with the rows that fit
    /// when the screen leaves less room than it wants.
    private func place() {
        guard let frame = screenFrame() else { return }
        if frame.height < listLayout.size.height {
            let fit = Int((frame.height - 2 * GraphCanvasPickerListLayout.paddingY) / listLayout.rowHeight)
            listLayout = GraphCanvasPickerListLayout(width: listWidth, font: font, rowCount: max(1, fit))
        }
        if host.isShown {
            host.setFrame(frame)
        } else {
            host.show(at: frame)
        }
    }

    private func reframe() {
        guard state.isOpen, host.isShown, let frame = screenFrame() else { return }
        host.setFrame(frame)
    }

    private func screenFrame() -> CGRect? {
        listStyle.shell.screenFrame(
            hangingFrom: listAnchor?() ?? input.layout.chrome, in: input, anchor: self,
            contentHeight: listLayout.size.height
        )
    }
}
