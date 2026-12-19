import SwiftUI

/// The pure rules of a one-stop cursor: where the keyboard starts, and what a key does.
enum PVKeyboardCursor {
    /// Where the keyboard starts in `ids`: the first of `preferences` that is listed and enabled,
    /// else the first enabled id; nil when there is none.
    static func entry<ID: Hashable>(ids: [ID], preferences: [ID?], isDisabled: (ID) -> Bool = { _ in false }) -> ID? {
        for case let preference? in preferences where ids.contains(preference) && !isDisabled(preference) {
            return preference
        }
        return ids.first { !isDisabled($0) }
    }

    /// What `key` does with the cursor at `index` in `ids` (-1: on none): the kit's list keys, with
    /// ← and → read as ↑ and ↓ on a horizontal axis (where ↑ and ↓ do nothing). An empty list ignores
    /// every key.
    static func action<ID: Hashable>(
        for key: KeyEquivalent,
        option: Bool,
        axis: Axis,
        index: Int,
        ids: [ID],
        isDisabled: (ID) -> Bool = { _ in false }
    ) -> PVListKeyAction {
        let mapped: KeyEquivalent
        switch (axis, key) {
        case (.horizontal, .leftArrow): mapped = .upArrow
        case (.horizontal, .rightArrow): mapped = .downArrow
        case (.horizontal, .upArrow), (.horizontal, .downArrow): return .ignore
        default: mapped = key
        }
        return PVListKeyboard.action(
            for: mapped, option: option, index: index, count: ids.count,
            isDisabled: { ids.indices.contains($0) && isDisabled(ids[$0]) }
        )
    }
}

extension PVKeyboardCursor {
    /// What a key does to the cursor once its action is read.
    enum Outcome<ID: Hashable>: Equatable {
        /// The cursor goes to `id`; `announces` is false when it was already there, which says nothing.
        case move(to: ID, announces: Bool)
        /// The row `id` is activated.
        case activate(ID)
        case ignored
    }

    /// The outcome of `action` with the cursor on `cursor` in `ids`: a move onto the row the cursor
    /// is on (a key at an end of the list) is handled and says nothing; an activation of a disabled
    /// row or one that is not listed is ignored.
    static func outcome<ID: Hashable>(
        of action: PVListKeyAction,
        cursor: ID?,
        ids: [ID],
        isDisabled: (ID) -> Bool = { _ in false }
    ) -> Outcome<ID> {
        switch action {
        case .move(let next):
            guard ids.indices.contains(next) else { return .ignored }
            return .move(to: ids[next], announces: ids[next] != cursor)
        case .activate(let row):
            guard ids.indices.contains(row), !isDisabled(ids[row]) else { return .ignored }
            return .activate(ids[row])
        case .ignore:
            return .ignored
        }
    }

    /// What a cursor has spoken. The cursor's entry on gaining focus is never spoken.
    enum Speech: Equatable {
        /// A move the keys make and an activation speak; the cursor following a changed `entry` does not.
        case keys
        /// Every move of the cursor speaks, the cursor following a changed `entry` included, and an
        /// activation speaks nothing of its own: the list whose rows are places, where choosing one
        /// moves the selection it follows.
        case everyMove

        /// The id `outcome` speaks, if any.
        func spoken<ID: Hashable>(_ outcome: Outcome<ID>) -> ID? {
            switch outcome {
            case .move(let id, let announces): announces ? id : nil
            case .activate(let id): self == .keys ? id : nil
            case .ignored: nil
            }
        }

        /// Whether the stop carries the item the ring is on as its VoiceOver value: a region whose items are
        /// not rows of their own.
        var valuesTheStop: Bool { self == .keys }

        /// Whether the cursor following a changed `entry` is spoken.
        var speaksEntryChange: Bool { self == .everyMove }
    }

    /// What the cursor last had spoken: a row, and how many times one has been spoken, so the same
    /// row can be spoken again (a Return on it) and `pvAnnounce(changesOf:)` still sees a change.
    struct Announcement<ID: Hashable>: Equatable {
        var id: ID
        var generation = 0

        /// This announcement followed by one of `next`.
        func then(_ next: ID) -> Announcement { Announcement(id: next, generation: generation + 1) }
    }
}

private struct PVKeyboardCursorModifier<ID: Hashable, V: Hashable>: ViewModifier {
    let ids: [ID]
    @Binding var cursor: ID?
    let focus: FocusState<V?>.Binding
    let equals: V
    let axis: Axis
    let isDisabled: (ID) -> Bool
    let entry: [ID?]
    let onActivate: (ID) -> Void
    let spoken: (ID) -> String?
    let speech: PVKeyboardCursor.Speech
    /// What a key last moved the cursor to or activated, so VoiceOver speaks a move or an activation
    /// and never an entry.
    @State private var announcement: PVKeyboardCursor.Announcement<ID>?

    private var isFocused: Bool { focus.wrappedValue == equals }

    func body(content: Content) -> some View {
        content
            .focusable(interactions: .activate)
            .focusEffectDisabled()
            .focused(focus, equals: equals)
            .pvRegionEntryPoint()
            .onChange(of: isFocused) { _, focused in
                if focused { land() }
            }
            .onChange(of: entry) {
                // A move the keys made changes the preferences that name the cursor; only an entry
                // that now resolves elsewhere moves it.
                if isFocused, resolvedEntry != cursor { land(speaking: speech.speaksEntryChange) }
            }
            .accessibilityValue(Text(verbatim: stopValue))
            .pvAnnounce(changesOf: announcement) { _, new in spoken(new.id) }
            .onKeyPress(
                keys: [
                    .upArrow, .downArrow, .leftArrow, .rightArrow, .home, .end, .pageUp, .pageDown, .return, .space,
                ],
                phases: .down,
                action: handle
            )
            .pvScrollsRowIntoView(cursor)
    }

    /// The item the ring is on, for VoiceOver to read after the stop's name on entering it.
    private var stopValue: String {
        guard speech.valuesTheStop, isFocused, let cursor else { return "" }
        return spoken(cursor) ?? ""
    }

    private var resolvedEntry: ID? {
        PVKeyboardCursor.entry(ids: ids, preferences: entry, isDisabled: isDisabled)
    }

    /// The cursor goes to the entry stop, and nothing is spoken for it unless `speaking`.
    private func land(speaking: Bool = false) {
        announcement = nil
        cursor = resolvedEntry
        if speaking, let entry = resolvedEntry { announce(entry) }
    }

    private func handle(_ press: KeyPress) -> KeyPress.Result {
        guard press.modifiers.isDisjoint(with: [.command, .control, .shift]) else { return .ignored }
        let index = cursor.flatMap { ids.firstIndex(of: $0) } ?? -1
        let action = PVKeyboardCursor.action(
            for: press.key, option: press.modifiers.contains(.option), axis: axis, index: index, ids: ids,
            isDisabled: isDisabled
        )
        let outcome = PVKeyboardCursor.outcome(of: action, cursor: cursor, ids: ids, isDisabled: isDisabled)
        switch outcome {
        case .move(let next, _):
            cursor = next
        case .activate(let id):
            onActivate(id)
        case .ignored:
            return .ignored
        }
        if let id = speech.spoken(outcome) { announce(id) }
        return .handled
    }

    private func announce(_ id: ID) {
        announcement = announcement?.then(id) ?? PVKeyboardCursor.Announcement(id: id)
    }
}

extension View {
    /// Makes this view one Tab stop over `ids`, the keyboard's place among them held in `cursor`: the
    /// kit's list keys move it (↑ ↓ on a vertical axis, ← → on a horizontal one), Return or Space
    /// calls `onActivate` for it, a move and an activation are spoken through `spoken`, and the row it is on scrolls into
    /// view. The caller's rows take no stop of their own, carry `.id(_:)` of their id, and draw the
    /// focus ring on the cursor's row while `focus` is `equals`.
    ///
    /// The cursor lands on `PVKeyboardCursor.entry` of `entry` (the first listed, enabled id of the
    /// preferences, else the first enabled) when the view gains focus, and again when `entry` changes
    /// while it has it; leaving keeps the cursor. The caller owns the cursor's storage and adds any
    /// `pvRegionEntry(rank:)` mark outside this modifier. `speech` says what is spoken (a move and an
    /// activation by default). It draws nothing.
    func pvKeyboardCursor<ID: Hashable, V: Hashable>(
        ids: [ID],
        cursor: Binding<ID?>,
        focus: FocusState<V?>.Binding,
        equals: V,
        axis: Axis = .vertical,
        isDisabled: @escaping (ID) -> Bool = { _ in false },
        entry: [ID?],
        onActivate: @escaping (ID) -> Void,
        speech: PVKeyboardCursor.Speech = .keys,
        spoken: @escaping (ID) -> String?
    ) -> some View {
        modifier(PVKeyboardCursorModifier(
            ids: ids, cursor: cursor, focus: focus, equals: equals, axis: axis, isDisabled: isDisabled,
            entry: entry, onActivate: onActivate, spoken: spoken, speech: speech
        ))
    }
}
