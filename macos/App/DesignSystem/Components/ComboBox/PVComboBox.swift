@preconcurrency import AppKit
import SwiftUI

/// One row in a `PVComboBox` list. `subtext` is the secondary line the
/// default row renders under the label; it is matched by the filter too, so
/// a caller can put a machine key there and let the researcher type either.
/// `spokenLabel` is what VoiceOver says for the row, both when the list speaks
/// it highlighted and when the cursor reads it; it is the label unless the row
/// says more (a record's kind, its ref).
struct PVComboBoxOption: Identifiable, Equatable {
    let value: String
    let label: String
    let subtext: String
    let isDisabled: Bool
    let spokenLabel: String

    var id: String { value }

    init(
        value: String, label: String, subtext: String = "", isDisabled: Bool = false, spokenLabel: String? = nil
    ) {
        self.value = value
        self.label = label
        self.subtext = subtext
        self.isDisabled = isDisabled
        self.spokenLabel = spokenLabel ?? label
    }
}

// MARK: - Pure helpers

/// Filtering and highlight rules, split out so they can be unit-tested
/// without a view — same split as `PVTableTypeSelectMatcher`.
enum PVComboBoxMatch {
    /// Contains matches, in three bands, then the caller's order inside a band:
    /// the label starts with the query, a later word starts with it, then any
    /// other contains match including subtext only. Substring, not prefix: a
    /// key like `publication-date` should be findable by typing `date`. Case,
    /// accents, punctuation and word breaks never matter (`TextMatch`).
    static func filter(_ options: [PVComboBoxOption], query: String) -> [PVComboBoxOption] {
        let q = TextMatch.Query(query)
        guard !q.isEmpty else { return options }
        return options.enumerated().compactMap { index, option -> (band: Int, index: Int, option: PVComboBoxOption)? in
            let labelKey = TextMatch.key(option.label)
            guard q.matchesKey(labelKey) || q.matches(option.subtext) else { return nil }
            return (band(for: option, labelKey: labelKey, query: q), index, option)
        }
        .sorted { lhs, rhs in
            if lhs.band != rhs.band { return lhs.band < rhs.band }
            return lhs.index < rhs.index
        }
        .map(\.option)
    }

    /// ``filter(_:query:)`` with a `pinned` row last: always listed, never filtered, never ranked.
    static func filter(_ options: [PVComboBoxOption], query: String, pinned: PVComboBoxOption?) -> [PVComboBoxOption] {
        listed(filter(options, query: query), pinned: pinned)
    }

    /// `options` unfiltered (no query, or a list the caller already filtered) with the `pinned` row last.
    static func listed(_ options: [PVComboBoxOption], pinned: PVComboBoxOption?) -> [PVComboBoxOption] {
        options + (pinned.map { [$0] } ?? [])
    }

    /// What choosing a row does: a value is written to the selection; the pinned row is an action that hands
    /// the typed text to the caller and leaves the selection alone.
    enum Pick: Equatable {
        case select(PVComboBoxOption)
        case pinned(typed: String)
    }

    /// The outcome of choosing `option`. `typedQuery` is what the researcher typed, empty when the field shows its
    /// committed label.
    static func pick(_ option: PVComboBoxOption, pinned: PVComboBoxOption?, typedQuery: String) -> Pick {
        isPinned(option, pinned: pinned)
            ? .pinned(typed: typedQuery.trimmingCharacters(in: .whitespacesAndNewlines))
            : .select(option)
    }

    /// Whether Tab takes the highlighted row: never the pinned action.
    static func tabTakes(_ option: PVComboBoxOption, pinned: PVComboBoxOption?) -> Bool {
        !isPinned(option, pinned: pinned)
    }

    /// Whether `option` is the pinned action row: it is never a value, so it is never checked as the selection.
    static func isPinned(_ option: PVComboBoxOption, pinned: PVComboBoxOption?) -> Bool {
        option == pinned
    }

    /// 0 label prefix, 1 a later word prefix, 2 any other contains match.
    private static func band(for option: PVComboBoxOption, labelKey: String, query: TextMatch.Query) -> Int {
        if query.isPrefix(ofKey: labelKey) { return 0 }
        if TextMatch.words(option.label).dropFirst().contains(where: { query.isPrefix(ofKey: $0) }) { return 1 }
        return 2
    }

    /// Whether the box tells its caller about a reset it made itself (a click
    /// away or Escape putting the committed label back). Only a remote caller
    /// follows the field's text; a local filter reads the box's own state.
    static func reportsRestore(isRemote: Bool, old: String, new: String) -> Bool {
        isRemote && old != new
    }

    /// What Return does in the field.
    enum ReturnAction: Equatable {
        /// Commit the highlighted row at this index.
        case commit(Int)
        /// Let the key reach the enclosing form's `.onSubmit` or a sheet's
        /// default button.
        case submit
        /// Take the key and do nothing.
        case swallow
    }

    /// Return passes on only when the field shows its pick, so a form never
    /// acts on a pick the field no longer shows.
    static func returnAction(activeIndex: Int, optionCount: Int, query: String, committedLabel: String) -> ReturnAction {
        if (0..<optionCount).contains(activeIndex) { return .commit(activeIndex) }
        return query == committedLabel ? .submit : .swallow
    }
}

/// Renders `text` with the matched span wearing the highlighter mark.
enum PVComboBoxHighlight {
    static func attributed(_ text: String, query: String) -> AttributedString {
        var full = AttributedString(text)
        // The span `TextMatch` matched, so the highlight lands where the
        // filter matched.
        guard let range = TextMatch.range(of: TextMatch.Query(query), in: text),
              let attributed = Range(range, in: full) else {
            return full
        }
        // Typed `AttributeContainer` subscripts — not `.backgroundColor` /
        // `.foregroundColor` dynamic members — avoid Swift 6 key-path
        // Sendable warnings that otherwise spam every `PVComboBox` call site.
        var mark = AttributeContainer()
        mark[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self] =
            PVColor.markBackground
        mark[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] =
            PVColor.markForeground
        full[attributed].mergeAttributes(mark)
        return full
    }
}

// MARK: - Default row

/// The `plain` row kind: label, and a muted second line when the option has
/// `subtext`. Both lines carry the match highlight.
struct PVComboBoxPlainRow: View {
    let option: PVComboBoxOption
    let query: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(PVComboBoxHighlight.attributed(option.label, query: query))
                .font(PVFont.body(size: PVTypeScale.bodySmall))
                .foregroundStyle(PVColor.textPrimary)
                .lineLimit(1)
            if !option.subtext.isEmpty {
                Text(PVComboBoxHighlight.attributed(option.subtext, query: query))
                    .font(PVFont.body(size: PVTypeScale.micro))
                    .foregroundStyle(PVColor.textMuted)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// How a combo box committed its selection. The form chooses the next field.
enum PVComboCommitVia: Equatable {
    case click
    case `return`
    case tab
}

// MARK: - ComboBox

/// A searchable single-select field — the design system's
/// `components/forms/ComboBox.jsx`, ported for macOS 14.
///
/// It replaces a `PVSelect` wherever the pool is long enough that scanning a
/// popup menu is worse than typing: the field filters as you type, arrow keys
/// walk the list, and Return commits.
///
/// **Interaction contract** (all of it is load-bearing — the web component
/// documents why):
/// - The field's text is seeded from the committed option's label, so *having
///   text* is not the same as *having typed*. Only typed text filters, which
///   is why re-opening the field shows the whole list rather than just the row
///   already chosen.
/// - Spotlight rule: while there is a query the top hit is pre-highlighted so
///   Return takes it. With no query nothing is highlighted — it is a browse
///   list. Return with no highlighted row reaches the form only when the
///   field shows its pick (`PVComboBoxMatch.returnAction`).
/// - Arrow keys **clamp** at the ends rather than cycling, matching `NSMenu`.
///   ⌘↑/⌘↓ and Home/End jump to the ends; Page Up/Down move by 8
///   (`PVPopupListHighlight`).
/// - Escape is two-stage: close the list, then abandon the typed text.
/// - Clicking anywhere outside the field or its list closes the list **and
///   blurs the field** — outside means done. Clicking the field itself
///   reopens a closed list.
/// - The pointer and the keyboard drive the *same* highlight, so there is no
///   separate hover state.
///
/// **The list is a child window, not an overlay.** A SwiftUI overlay is
/// clipped by any enclosing `ScrollView` and by the app window, which makes it
/// useless for a field near the bottom of a scrolling inspector. `NSMenu`,
/// `NSComboBox` and Spotlight all draw into their own borderless window for
/// exactly that reason, and so does this: the kit's `.pvPopupList` shows it,
/// closed through `.pvPopup`, and `PVPopupListPlacement` positions it
/// in screen coordinates against the field, so it clips to the *display*
/// rather than to any view, may extend past the app window's edge, and is
/// placed strictly outside the field so it can never cover what you type. The
/// window never becomes key, so the text field keeps focus and keeps handling
/// keys while the list is open.
///
/// **Content is the caller's.** The box owns the field, the list window,
/// keyboard and pointer, highlight and the row / empty-line chrome; what a row
/// and the empty line *say* comes in through `row` and `emptyText`. The kit ships
/// one generic row (`PVComboBoxPlainRow`: label + subtext) and a plain-text
/// empty line (`emptyLabel` inits); anything domain-shaped — a person row, a
/// type mark — is a feature view passed as `row`, and an empty line that
/// changes with the caller's state (a hint, a failure's message) is text passed
/// as `emptyText` through the general init. It never grows row kinds.
///
/// **The list speaks** (`pvPopupList`): the count, or the empty line, when
/// results land, and each highlighted option with its position
/// (`PVPopupListSpeech`); a row says its option's `spokenLabel`.
///
/// **Remote results** (S9-11): set `onQueryChange` and the box stops
/// filtering — the caller runs the search and passes the results as
/// `options`, keeping the committed option among them so its label stays in
/// the field. `isLoading` is true while that search runs: with no options in
/// yet the list shows a searching line in place of the empty line, and
/// options already in stay on screen until the new ones replace them
/// (`PVPopupListLineKind`). A failed search is the caller's `emptyText`
/// line. When the options change while the list is open the box lands on the
/// first hit again, as the omnibar does. When the box resets the field itself (a click away, the second
/// Escape) it reports the restored text through `onQueryChange` too, so the
/// caller's query and results follow the field (`PVComboBoxMatch.reportsRestore`).
///
/// **Not ported** (add here on demand, the way `PVSidebarNav` was): the
/// multi-select token field and the "use what you typed" create row. No call
/// site needs them yet.
struct PVComboBox<Row: View>: View {
    /// The committed option's `value`; empty means nothing is chosen.
    @Binding var selection: String
    let options: [PVComboBoxOption]
    var size: PVControlSize = .md
    var placeholder: (any PVCopy)?
    var isInvalid: Bool = false
    var maxListHeight: CGFloat = 288
    /// Accessibility label for the field and its list — components never
    /// invent their own (`docs/macos-client-patterns.md` §5).
    let label: any PVCopy
    var accessibilityIdentifierPrefix: String?
    /// Runs after the selection is written. A forward Tab asks the form
    /// whether to take the key. Return true to move focus inside the form.
    var onCommit: ((String, PVComboCommitVia) -> Bool)? = nil
    /// When set, the text field is bound to the host's `FocusState`.
    var focus: PVFieldFocus? = nil
    /// Remote results: called with each typed query; the caller filters and
    /// passes the results as `options`. Nil filters locally.
    var onQueryChange: ((String) -> Void)?
    /// Remote results: true while the caller's search runs. See the type's
    /// "Remote results" note.
    var isLoading: Bool = false
    /// A row listed last whatever the query, as the canvas picker's pinned row is: an action (New term…), never
    /// written to `selection`, never taken by Tab. Return on it, even as the only row, or a click runs `onPinned`
    /// with the typed text, and the box shows its selection's label or placeholder again, as on Escape.
    var pinnedOption: PVComboBoxOption? = nil
    var onPinned: ((String) -> Void)? = nil
    /// One option's row content, given the typed query to highlight.
    @ViewBuilder var row: (PVComboBoxOption, String) -> Row
    /// The list's line when no option shows, given the typed query (empty
    /// when nothing is typed). The box draws it and VoiceOver hears the same text.
    let emptyText: (String) -> String

    @State private var query = ""
    /// Whether the current text came from the keyboard rather than from
    /// mirroring the committed label. Only typed text filters.
    @State private var isDirty = false
    @State private var isOpen = false
    /// The highlighted row. The keyboard and the pointer both drive it —
    /// there is no separate hover state.
    @State private var highlight = PVPopupListHighlight()
    /// Natural height of `rowsStack`, reported by `measuringRows`. The popup
    /// window is sized from this rather than from anything inside it, and
    /// stays down until the open menu's rows have reported one.
    @State private var measurement = PVPopupListMeasurement()
    @FocusState private var isFocused: Bool

    /// Gutter that holds the committed row's checkmark. Every row reserves it
    /// so labels stay aligned whether or not one is checked.
    private static var checkGutter: CGFloat { 22 }
    /// How tall the popup wants to be: the rows plus the list's own padding.
    /// The coordinator clamps this to `maxListHeight` and to the room on
    /// screen, and the scroller takes up whatever it lands on.
    private var desiredPopupHeight: CGFloat {
        PVPopupListCard<EmptyView>.height(rows: measurement.height)
    }

    private var selectedOption: PVComboBoxOption? {
        options.first { $0.value == selection }
    }

    private var selectedLabel: String {
        selectedOption?.label ?? ""
    }

    /// True only when the researcher typed something — see `isDirty`.
    private var hasTypedQuery: Bool {
        isDirty && !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var visibleOptions: [PVComboBoxOption] {
        guard onQueryChange == nil else { return PVComboBoxMatch.listed(options, pinned: pinnedOption) }
        return hasTypedQuery
            ? PVComboBoxMatch.filter(options, query: query, pinned: pinnedOption)
            : PVComboBoxMatch.listed(options, pinned: pinnedOption)
    }

    /// The query the rows highlight against — empty unless the user typed.
    private var highlightQuery: String {
        hasTypedQuery ? query.trimmingCharacters(in: .whitespacesAndNewlines) : ""
    }

    var body: some View {
        field
            .background {
                if isOpen {
                    measuringRows
                }
            }
            .pvPopupList(
                isPresented: popupPresented,
                isMeasured: measurement.isMeasured,
                maxHeight: maxListHeight,
                // Only things that change the window's *size* are passed
                // as metrics. The highlight changes on every mouse move,
                // and re-framing the window that often tore down click
                // handling inside it.
                contentHeight: desiredPopupHeight,
                speech: isOpen ? speech : nil
            ) {
                openList
            }
            .onChange(of: selectedLabel, initial: true) { _, newValue in
                // Mirror an externally-set value into the field, but not over
                // the top of someone mid-edit. The exception is the selection
                // being cleared or dropping out of `options` — the caller
                // does that after acting on the choice (assigning the field
                // removes it from the pool), and the field must not go on
                // showing a label that no longer names anything.
                guard !fieldIsFocused || selectedOption == nil else { return }
                query = newValue
                isDirty = false
            }
            .onChange(of: fieldIsFocused) { _, focused in
                // Losing focus closes the list and restores the field. Gaining
                // focus alone does **not** open — a sheet that lands first
                // responder on this field (Add Source) would otherwise pop the
                // list immediately. Open comes from a click, a keystroke, or
                // an arrow / Home / End / Page key. A click away on something
                // that takes no focus (a button, a label, empty chrome) closes
                // through the presenter, which calls `dismissAndBlur`, which
                // resigns focus and lands back here.
                if !focused { closeAndRestore() }
            }
            .onChange(of: isOpen) { _, open in
                if open { return }
                highlight.clear()
                measurement.reset()
            }
            .onChange(of: isOpen && onQueryChange != nil ? options.map(\.id) : []) {
                // Remote results arriving land on their first hit, as the omnibar's do. A closed or
                // local box keys on nothing, so it computes no ids.
                if isOpen, onQueryChange != nil { resetActiveRow() }
            }
    }

    /// What the list shows, for VoiceOver.
    private var speech: PVPopupListSpeech {
        let options = visibleOptions
        return PVPopupListSpeech(
            rows: options, highlight: highlight, isLoading: isLoading,
            emptyLine: options.isEmpty ? emptyText(highlightQuery) : nil, label: \.spokenLabel
        )
    }

    /// The list's presentation. The presenter (`.pvPopup`, through
    /// `.pvPopupList`) closes it on a click away or an app switch, which is
    /// `dismissAndBlur`; the box's own closes (a commit, Escape, Tab, focus
    /// loss) set `isOpen` directly and do not blur. The guard keeps a close
    /// queued behind another close from blurring a field that already closed.
    private var popupPresented: Binding<Bool> {
        Binding(
            get: { isOpen },
            set: { open in
                if !open, isOpen { dismissAndBlur() }
            }
        )
    }

    /// Host focus when the form bound one; otherwise the field's own.
    private var fieldIsFocused: Bool { focus.isActive(own: isFocused) }

    // MARK: Field

    private var field: some View {
        fieldText
            .onKeyPress(action: handleKey)
            .modifier(PVInputChrome(
                size: size,
                isFocused: fieldIsFocused,
                isInvalid: isInvalid,
                leadingIconInset: true
            ))
            .overlay(alignment: .leading) {
                PVIcon(.search, size: PVInputChrome.iconSize)
                    .foregroundStyle(PVColor.textFaint)
                    .padding(.leading, PVInputChrome.horizontalInset)
                    .allowsHitTesting(false)
            }
            // Clicking a focused field whose list is closed (Escape closed
            // it, or a commit did) reopens it — without this the component
            // is stuck until focus leaves and comes back. Simultaneous, so
            // the text field still places the caret.
            .simultaneousGesture(TapGesture().onEnded {
                if !isOpen { open() }
            })
            .accessibilityLabel(label.pvText)
            .accessibilityIdentifier(accessibilityIdentifierPrefix ?? "")
    }

    private var fieldText: some View {
        TextField(text: typedText, prompt: placeholder?.pvText) { EmptyView() }
            .textFieldStyle(.plain)
            .pvNoSystemSuggestions()
            .modifier(PVFieldFocusModifier(host: focus, own: $isFocused))
    }

    /// The text binding the field edits. Only the *setter* marks the text as
    /// typed, which is what separates a keystroke from the code assigning
    /// `query` (mirroring a committed label, reverting on Escape, restoring
    /// on dismiss) — those assign `query` directly and leave `isDirty` alone.
    ///
    /// The same-value guard matters: `TextField` re-writes its binding when
    /// editing ends, and treating that write as typing reopened the list on
    /// blur. Only an actual change counts.
    private var typedText: Binding<String> {
        Binding(
            get: { query },
            set: { typed in
                guard typed != query else { return }
                query = typed
                isDirty = true
                isOpen = true
                resetActiveRow()
                onQueryChange?(typed)
            }
        )
    }

    // MARK: List

    /// The popup's rows. Absent while the menu is closed, so a shut field
    /// does not build an option view for every choice.
    @ViewBuilder
    private var openList: some View {
        if isOpen {
            list
        }
    }

    /// The scroller simply **fills** the popup window (inside `PVPopupListCard`):
    /// the window is the only thing that clamps its height. It deliberately does
    /// not also report an ideal height, since asking one view to both size the
    /// window and lay out inside it clips a row when the two disagree.
    private var list: some View {
        let options = visibleOptions
        return PVPopupListCard(
            rowIDs: options.map(\.id),
            activeID: highlight.current(count: options.count).map { options[$0].id }
        ) {
            rowsStack
        }
        .accessibilityLabel(label.pvText)
        .accessibilityIdentifier(identifier("list") ?? "")
    }

    /// The rows at their natural height. Shared by the scroller and by the
    /// hidden measuring copy behind the field, so the two can never disagree.
    private var rowsStack: some View {
        VStack(spacing: 0) {
            ForEach(Array(visibleOptions.enumerated()), id: \.element.id) { index, option in
                if option == pinnedOption {
                    // The action sits under a hairline: it is not a value of the list.
                    Rectangle()
                        .fill(PVColor.borderSubtle)
                        .frame(height: 1)
                        .padding(.vertical, PVSpacing.space2)
                        .accessibilityHidden(true)
                }
                rowView(option, index: index).id(option.id)
            }
            switch PVPopupListLineKind.of(rowCount: visibleOptions.count, isLoading: isLoading) {
            case .rows:
                EmptyView()
            case .loading:
                PVPopupListSearchingLine(gutter: Self.checkGutter)
                    .accessibilityIdentifier(identifier("loading") ?? "")
            case .empty:
                PVPopupListLine(gutter: Self.checkGutter) {
                    Text(verbatim: emptyText(highlightQuery))
                        .font(PVFont.body(size: PVTypeScale.bodySmall, italic: true))
                        .foregroundStyle(PVColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier(identifier("empty") ?? "")
            }
        }
    }

    /// The hidden copy of the rows that sizes the popup window: mounted only
    /// while the menu is open (`PVPopupListMeasure`).
    private var measuringRows: some View {
        PVPopupListMeasure(isActive: isOpen, onHeight: { measurement.record($0) }) {
            rowsStack
        }
    }

    /// The row — check gutter and padding — is owned here so every row stays
    /// aligned whatever the caller draws inside it; the shell is `PVPopupListRow`.
    private func rowView(_ option: PVComboBoxOption, index: Int) -> some View {
        PVPopupListRow(
            isActive: index == highlight.index,
            spokenLabel: option.spokenLabel,
            isSelected: !PVComboBoxMatch.isPinned(option, pinned: pinnedOption) && option.value == selection,
            isDisabled: option.isDisabled,
            onHighlight: {
                let options = visibleOptions
                highlight.hover(at: index, count: options.count, isDisabled: { options[$0].isDisabled })
            },
            onCommit: { _ = commit(option, via: .click) }
        ) {
            HStack(spacing: PVSpacing.space5) {
                // The pinned action wears a plus in the gutter, never a check.
                PVIcon(option == pinnedOption ? .plus : .check, size: 13)
                    .foregroundStyle(option == pinnedOption ? PVColor.textMuted : PVColor.accent)
                    .opacity(option == pinnedOption || option.value == selection ? 1 : 0)
                    .frame(width: Self.checkGutter)
                    .accessibilityHidden(true)
                row(option, highlightQuery)
            }
            .padding(.trailing, PVSpacing.space5)
            .padding(.vertical, PVSpacing.space3)
        }
        .accessibilityIdentifier(identifier("option.\(option.value)") ?? "")
    }

    // MARK: Behaviour

    private func open() {
        isOpen = true
        resetActiveRow()
    }

    /// Spotlight rule: a query pre-selects the top hit so Return takes it;
    /// with no query the list is a browse list and nothing is highlighted.
    private func resetActiveRow() {
        let options = visibleOptions
        highlight.reset(hasQuery: hasTypedQuery, count: options.count, isDisabled: { options[$0].isDisabled })
    }

    /// Writes the row, then asks the form. A forward Tab is taken when the
    /// form returns true.
    private func commit(_ option: PVComboBoxOption, via: PVComboCommitVia) -> Bool {
        guard !option.isDisabled else { return false }
        if case .pinned(let typed) = PVComboBoxMatch.pick(
            option, pinned: pinnedOption, typedQuery: hasTypedQuery ? query : ""
        ) {
            isOpen = false
            restoreQuery()
            onPinned?(typed)
            return false
        }
        selection = option.value
        query = option.label
        isDirty = false
        isOpen = false
        let claim = onCommit?(option.value, via) ?? false
        return via == .tab && claim
    }

    /// Dismissing abandons whatever was typed and puts the committed label
    /// back — the field is a picker, not free text.
    private func closeAndRestore() {
        isOpen = false
        restoreQuery()
    }

    /// Puts the committed label back in the field and tells a remote caller.
    private func restoreQuery() {
        let old = query
        query = selectedLabel
        isDirty = false
        if PVComboBoxMatch.reportsRestore(isRemote: onQueryChange != nil, old: old, new: query) {
            onQueryChange?(query)
        }
    }

    /// The popup's dismissal (click away, window resigning key). On top of
    /// closing, it resigns focus: clicking anywhere outside the field or its
    /// list means "I'm done here", and a field that kept its focus ring after
    /// that read as a bug.
    private func dismissAndBlur() {
        closeAndRestore()
        focus.resign(own: $isFocused)
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        if PVPopupListHighlight.isMovementKey(press.key) {
            // A closed list opens first (which may land on the top hit), then
            // the key moves from there.
            if !isOpen { open() }
            let options = visibleOptions
            highlight.move(
                press.key, command: press.modifiers.contains(.command),
                count: options.count, isDisabled: { options[$0].isDisabled }
            )
            return .handled
        }
        switch press.key {
        case _ where PVPopupListHighlight.isCommitKey(press.key):
            let options = visibleOptions
            switch PVComboBoxMatch.returnAction(
                activeIndex: highlight.index, optionCount: options.count, query: query, committedLabel: selectedLabel
            ) {
            case .commit(let index):
                _ = commit(options[index], via: .return)
                return .handled
            case .submit:
                return .ignored
            case .swallow:
                return .handled
            }
        case .escape:
            // Two-stage: close the list first, then abandon the typed text.
            // With neither left to undo, let Escape through — an enclosing
            // sheet or dialog still has to be dismissable from this field.
            if isOpen {
                isOpen = false
                return .handled
            }
            if query != selectedLabel {
                restoreQuery()
                return .handled
            }
            return .ignored
        case .tab:
            // Forward Tab commits the highlight and asks the form. The form
            // takes the key whenever another field follows this one.
            let options = visibleOptions
            if isOpen, let index = highlight.current(count: options.count),
               PVComboBoxMatch.tabTakes(options[index], pinned: pinnedOption)
            {
                if commit(options[index], via: .tab) { return .handled }
            }
            isOpen = false
            return focus?.claimTab(shift: false) ?? .ignored
        case .backTab:
            // Shift-Tab leaves the list alone unless the form has a previous
            // field to take the key.
            guard focus?.previous != nil else { return .ignored }
            isOpen = false
            return focus?.claimTab(shift: true) ?? .ignored
        default:
            return .ignored
        }
    }

    private func identifier(_ suffix: String) -> String? {
        accessibilityIdentifierPrefix.map { "\($0).\(suffix)" }
    }
}

extension PVComboBox {
    /// Caller-built rows and a caller-built empty text, given the typed query.
    init(
        selection: Binding<String>,
        options: [PVComboBoxOption],
        size: PVControlSize = .md,
        placeholder: (any PVCopy)? = nil,
        isInvalid: Bool = false,
        maxListHeight: CGFloat = 288,
        label: any PVCopy,
        accessibilityIdentifierPrefix: String? = nil,
        focus: PVFieldFocus? = nil,
        onCommit: ((String, PVComboCommitVia) -> Bool)? = nil,
        onQueryChange: ((String) -> Void)? = nil,
        isLoading: Bool = false,
        pinnedOption: PVComboBoxOption? = nil,
        onPinned: ((String) -> Void)? = nil,
        @ViewBuilder row: @escaping (PVComboBoxOption, String) -> Row,
        emptyText: @escaping (String) -> String
    ) {
        self.init(
            selection: selection,
            options: options,
            size: size,
            placeholder: placeholder,
            isInvalid: isInvalid,
            maxListHeight: maxListHeight,
            label: label,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            onCommit: onCommit,
            focus: focus,
            onQueryChange: onQueryChange,
            isLoading: isLoading,
            pinnedOption: pinnedOption,
            onPinned: onPinned,
            row: row,
            emptyText: emptyText
        )
    }
}

extension PVComboBox {
    /// Caller-built rows with a plain-text empty line.
    init(
        selection: Binding<String>,
        options: [PVComboBoxOption],
        size: PVControlSize = .md,
        placeholder: (any PVCopy)? = nil,
        emptyLabel: LocalizedStringResource,
        isInvalid: Bool = false,
        maxListHeight: CGFloat = 288,
        label: any PVCopy,
        accessibilityIdentifierPrefix: String? = nil,
        focus: PVFieldFocus? = nil,
        onCommit: ((String, PVComboCommitVia) -> Bool)? = nil,
        onQueryChange: ((String) -> Void)? = nil,
        isLoading: Bool = false,
        @ViewBuilder row: @escaping (PVComboBoxOption, String) -> Row
    ) {
        self.init(
            selection: selection,
            options: options,
            size: size,
            placeholder: placeholder,
            isInvalid: isInvalid,
            maxListHeight: maxListHeight,
            label: label,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            focus: focus,
            onCommit: onCommit,
            onQueryChange: onQueryChange,
            isLoading: isLoading,
            row: row,
            emptyText: { _ in L10n.string(emptyLabel) }
        )
    }
}

extension PVComboBox where Row == PVComboBoxPlainRow {
    /// The generic row (label plus optional muted subtext) and a plain-text
    /// empty line.
    init(
        selection: Binding<String>,
        options: [PVComboBoxOption],
        size: PVControlSize = .md,
        placeholder: (any PVCopy)? = nil,
        emptyLabel: LocalizedStringResource,
        isInvalid: Bool = false,
        maxListHeight: CGFloat = 288,
        label: any PVCopy,
        accessibilityIdentifierPrefix: String? = nil,
        focus: PVFieldFocus? = nil,
        onCommit: ((String, PVComboCommitVia) -> Bool)? = nil
    ) {
        self.init(
            selection: selection,
            options: options,
            size: size,
            placeholder: placeholder,
            emptyLabel: emptyLabel,
            isInvalid: isInvalid,
            maxListHeight: maxListHeight,
            label: label,
            accessibilityIdentifierPrefix: accessibilityIdentifierPrefix,
            focus: focus,
            onCommit: onCommit
        ) { option, query in
            PVComboBoxPlainRow(option: option, query: query)
        }
    }
}

private struct PVComboBoxPreview: View {
    @State private var selection = ""
    @State private var remoteSelection = ""

    var body: some View {
        VStack(alignment: .leading, spacing: PVSpacing.space7) {
            PVComboBox(
                selection: $selection,
                options: [
                    PVComboBoxOption(value: "f1", label: "Author", subtext: "author"),
                    PVComboBoxOption(value: "f2", label: "Publication date", subtext: "publication-date"),
                    PVComboBoxOption(value: "f3", label: "Publisher", subtext: "publisher"),
                    PVComboBoxOption(value: "f4", label: "Repository", subtext: "repository"),
                ],
                placeholder: L10n.SourceTypes.assignPlaceholder,
                emptyLabel: L10n.SourceTypes.assignNoMatch,
                label: L10n.SourceTypes.suggestedPickerLabel
            )
            // Remote results mid-search: the list shows the searching line.
            PVComboBox(
                selection: $remoteSelection,
                options: [],
                placeholder: L10n.SourceTypes.assignPlaceholder,
                emptyLabel: L10n.SourceTypes.assignNoMatch,
                label: L10n.SourceTypes.suggestedPickerLabel,
                onQueryChange: { _ in },
                isLoading: true
            ) { option, query in
                PVComboBoxPlainRow(option: option, query: query)
            }
            Text(verbatim: selection.isEmpty ? "nothing chosen" : selection)
                .font(PVFont.mono(size: PVTypeScale.micro))
                .foregroundStyle(PVColor.textMuted)
            Spacer()
        }
        .padding(PVSpacing.space9)
        .frame(width: 380, height: 420)
        .background(PVColor.surfaceCard)
    }
}

#Preview {
    PVComboBoxPreview()
}
