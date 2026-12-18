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
    /// The id a key last moved the cursor to, so VoiceOver speaks a move and never an entry.
    @State private var moved: ID?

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
                if isFocused, resolvedEntry != cursor { land() }
            }
            .pvAnnounce(changesOf: moved) { _, new in spoken(new) }
            .onKeyPress(
                keys: [
                    .upArrow, .downArrow, .leftArrow, .rightArrow, .home, .end, .pageUp, .pageDown, .return, .space,
                ],
                phases: .down,
                action: handle
            )
            .pvScrollsRowIntoView(cursor)
    }

    private var resolvedEntry: ID? {
        PVKeyboardCursor.entry(ids: ids, preferences: entry, isDisabled: isDisabled)
    }

    /// The cursor goes to the entry stop, and nothing is spoken for it.
    private func land() {
        moved = nil
        cursor = resolvedEntry
    }

    private func handle(_ press: KeyPress) -> KeyPress.Result {
        guard press.modifiers.isDisjoint(with: [.command, .control, .shift]) else { return .ignored }
        let index = cursor.flatMap { ids.firstIndex(of: $0) } ?? -1
        switch PVKeyboardCursor.action(
            for: press.key, option: press.modifiers.contains(.option), axis: axis, index: index, ids: ids,
            isDisabled: isDisabled
        ) {
        case .move(let next):
            guard ids.indices.contains(next) else { return .ignored }
            cursor = ids[next]
            moved = ids[next]
            return .handled
        case .activate(let row):
            guard ids.indices.contains(row), !isDisabled(ids[row]) else { return .ignored }
            onActivate(ids[row])
            return .handled
        case .ignore:
            return .ignored
        }
    }
}

extension View {
    /// Makes this view one Tab stop over `ids`, the keyboard's place among them held in `cursor`: the
    /// kit's list keys move it (↑ ↓ on a vertical axis, ← → on a horizontal one), Return or Space
    /// calls `onActivate` for it, a move is spoken through `spoken`, and the row it is on scrolls into
    /// view. The caller's rows take no stop of their own, carry `.id(_:)` of their id, and draw the
    /// focus ring on the cursor's row while `focus` is `equals`.
    ///
    /// The cursor lands on `PVKeyboardCursor.entry` of `entry` (the first listed, enabled id of the
    /// preferences, else the first enabled) when the view gains focus, and again when `entry` changes
    /// while it has it; leaving keeps the cursor. The caller owns the cursor's storage and adds any
    /// `pvRegionEntry(rank:)` mark outside this modifier. It draws nothing.
    func pvKeyboardCursor<ID: Hashable, V: Hashable>(
        ids: [ID],
        cursor: Binding<ID?>,
        focus: FocusState<V?>.Binding,
        equals: V,
        axis: Axis = .vertical,
        isDisabled: @escaping (ID) -> Bool = { _ in false },
        entry: [ID?],
        onActivate: @escaping (ID) -> Void,
        spoken: @escaping (ID) -> String?
    ) -> some View {
        modifier(PVKeyboardCursorModifier(
            ids: ids, cursor: cursor, focus: focus, equals: equals, axis: axis, isDisabled: isDisabled,
            entry: entry, onActivate: onActivate, spoken: spoken
        ))
    }
}
