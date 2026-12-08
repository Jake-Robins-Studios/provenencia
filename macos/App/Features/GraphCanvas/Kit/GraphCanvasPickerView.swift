import AppKit

/// A type-ahead picker for the canvas: a ``GraphCanvasInputView`` whose floating list opens
/// when something is typed (or on ↑ and ↓), filters the host's options, moves with the arrows,
/// picks with Return or a click, and clears then leaves with Escape.
///
/// The text path is the input's (IME, undo, VoiceOver). The rules are
/// ``GraphCanvasPickerState``'s; the list is a ``GraphCanvasPickerListView`` in a
/// `PVPopupWindowHost` panel framed by `PVPopupListPlacement.screenFrame`, closed by a
/// `PVPopupWatcherView` behind the field with the options `.pvPopupList` uses, and spoken through
/// `PVChangesAnnouncer`. The picker is the input's size; the list floats outside it, as wide as
/// the input's box. Tab goes to ``keyView``.
final class GraphCanvasPickerView: NSView {
    private let font: NSFont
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

    /// The field's text. Setting it is the host's: it closes the list and never opens it.
    var text: String {
        get { state.query }
        set {
            refilter(for: newValue)
            state.setQuery(newValue)
            sync()
        }
    }

    /// An enabled option was picked, by Return or a click.
    var onPick: ((PVComboBoxOption) -> Void)?
    /// Only `.cancel`: Escape with nothing left to clear.
    var onCommand: ((GraphCanvasControlCommand) -> Void)?

    /// `emptyLine` receives the trimmed query and returns the line shown when nothing matches.
    init(
        width: CGFloat, font: NSFont, placeholder: String, accessibilityLabel: String,
        emptyLine: @escaping (String) -> String
    ) {
        let layout = GraphCanvasInputLayout(width: width, font: font)
        self.font = font
        self.emptyLine = emptyLine
        input = GraphCanvasInputView(
            layout: layout, font: font, text: "", placeholder: placeholder,
            accessibilityLabel: accessibilityLabel
        )
        listView = GraphCanvasPickerListView(font: font)
        listLayout = GraphCanvasPickerListLayout(width: layout.chrome.width, font: font, rowCount: 0)
        host = PVPopupWindowHost(hasShadow: true, content: listView)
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
        }
        input.onOtherCommand = { [weak self] selector in
            guard let self, let move = PVPopupListHighlight.Move(selector: selector) else { return false }
            let taken = state.move(move, matches: matches, shownRows: listLayout.shownRows)
            if taken { sync() }
            return taken
        }
        input.onCommand = { [weak self] command in
            guard let self else { return }
            switch command {
            case .submit:
                pick(row: nil)
            case .cancel:
                let leaves = state.escape()
                refilter(for: state.query)
                sync()
                if leaves { onCommand?(.cancel) }
            }
        }
        input.onFocusChange = { [weak self] focused in
            guard let self, !focused else { return }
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
        listView.onPick = { [weak self] row in self?.pick(row: row) }
    }

    private func pick(row: Int?) {
        guard let option = state.pick(row: row, matches: matches) else { return }
        refilter(for: state.query)
        sync()
        onPick?(option)
    }

    // MARK: Presentation

    private func refilter(for query: String) {
        matches = PVComboBoxMatch.filter(options, query: query)
    }

    /// Brings the field, the list, the watcher and the speech in line with `state`. The state's
    /// query is the field's one source: no handler writes the field's text.
    private func sync() {
        if input.text != state.query { input.text = state.query }
        let trimmed = state.trimmedQuery
        let empty = emptyLine(trimmed)
        if state.isOpen {
            listLayout = GraphCanvasPickerListLayout(
                width: input.layout.chrome.width, font: font, rowCount: matches.count
            )
            place()
            listView.show(
                rows: matches, highlighted: state.highlight.current(count: matches.count),
                firstVisible: state.firstVisibleRow, query: trimmed,
                emptyLine: matches.isEmpty ? empty : nil, layout: listLayout
            )
        } else {
            host.hide()
        }
        watcher.isPresented = state.isOpen
        announcer.change(
            to: state.speech(matches: matches, emptyLine: empty), isSame: { $0 == $1 },
            suppressed: false, priority: .medium, utterance: PVPopupListSpeech.utterance
        )
    }

    /// Frames the open list under the input's box, and rebuilds the layout with the rows that fit
    /// when the screen leaves less room than it wants.
    private func place() {
        guard let frame = screenFrame() else { return }
        if frame.height < listLayout.size.height {
            let fit = Int((frame.height - 2 * GraphCanvasPickerListLayout.paddingY) / listLayout.rowHeight)
            listLayout = GraphCanvasPickerListLayout(
                width: input.layout.chrome.width, font: font, rowCount: max(1, fit)
            )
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
        guard let window else { return nil }
        let chrome = input.layout.chrome
        let chromeOnScreen = window.convertToScreen(input.convert(chrome, to: nil))
        return PVPopupListPlacement.screenFrame(
            anchor: self, anchorRect: chromeOnScreen, width: chrome.width, alignment: .leading,
            contentHeight: listLayout.size.height, maxHeight: listLayout.size.height
        )
    }
}
