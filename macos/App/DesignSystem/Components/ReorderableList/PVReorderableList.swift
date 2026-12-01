import SwiftUI
import AppKit

/// Six-dot grip (2×3), matching the design-system `grip-vertical` affordance.
private struct PVReorderGrip: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<2, id: \.self) { _ in
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .frame(width: 2.5, height: 2.5)
                    }
                }
            }
        }
        .frame(width: 14, height: 14)
        .accessibilityHidden(true)
    }
}

/// What a reorderable row hands its grip: the row's name, the focus handle the list holds for
/// it, and the one-place moves it has (nil at an end). The list builds it for each row.
struct PVReorderRowMoves {
    let label: String
    let focus: PVFieldFocus
    let moveUp: (@MainActor () -> Void)?
    let moveDown: (@MainActor () -> Void)?
}

private struct PVReorderRowMovesKey: EnvironmentKey {
    // The moves hold non-Sendable closures; environment storage is main-actor UI only.
    nonisolated(unsafe) static let defaultValue: PVReorderRowMoves? = nil
}

extension EnvironmentValues {
    /// The moves of the nearest enclosing ``PVReorderableList`` row, which its ``PVReorderHandle`` reads.
    var pvReorderRowMoves: PVReorderRowMoves? {
        get { self[PVReorderRowMovesKey.self] }
        set { self[PVReorderRowMovesKey.self] = newValue }
    }
}

/// Grip for reorderable rows (Metadata order, later lists). In a ``PVReorderableList`` row it is a
/// Tab stop that names its row: ⌥↑ / ⌥↓ on the focused grip move the row one place, and VoiceOver
/// gets Move up and Move down actions. A drag from it moves the row through the `List`.
///
/// Do not attach a local `DragGesture` here; it steals the `List` / `onMove` reorder gesture that
/// actually changes order. Outside a list row the grip is a hidden glyph.
struct PVReorderHandle: View {
    /// The handle's frame width; a row that lines up with it reads this.
    static let width: CGFloat = 20

    @Environment(\.pvReorderRowMoves) private var moves

    var body: some View {
        let glyph = PVReorderGrip()
            .foregroundStyle(PVColor.textFaint)
            .frame(width: Self.width, height: Self.width)
            .contentShape(Rectangle())
            .onHover { hovering in
                if hovering {
                    NSCursor.openHand.set()
                } else {
                    NSCursor.arrow.set()
                }
            }
        if let moves {
            glyph
                .pvFocusRing(moves.focus.isActive(), cornerRadius: PVRadius.sm)
                .pvFieldFocus(moves.focus)
                .focusEffectDisabled()
                .onKeyPress(keys: [.upArrow, .downArrow], phases: .down) { press in
                    guard let delta = PVListKeyboard.reorderDelta(for: press.key, modifiers: press.modifiers)
                    else { return .ignored }
                    if let move = delta < 0 ? moves.moveUp : moves.moveDown { move() }
                    return .handled
                }
                .accessibilityElement()
                .accessibilityLabel(L10n.DesignSystem.reorderHandleNamed(label: moves.label))
                .accessibilityActions {
                    if let moveUp = moves.moveUp {
                        Button(action: moveUp) { Text(L10n.DesignSystem.reorderMoveUp) }
                    }
                    if let moveDown = moves.moveDown {
                        Button(action: moveDown) { Text(L10n.DesignSystem.reorderMoveDown) }
                    }
                }
        } else {
            glyph.accessibilityHidden(true)
        }
    }
}

private struct PVReorderRowHeightsKey: PreferenceKey {
    // Dictionary isn't Sendable; PreferenceKey storage is main-actor UI only.
    nonisolated(unsafe) static let defaultValue: [AnyHashable: CGFloat] = [:]

    static func reduce(
        value: inout [AnyHashable: CGFloat],
        nextValue: () -> [AnyHashable: CGFloat]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { max($0, $1) })
    }
}

/// A plain vertical list whose rows can be reordered by drag, by ⌥↑ / ⌥↓ on a row's
/// ``PVReorderHandle``, and by VoiceOver's Move up and Move down.
///
/// Feature screens own the row chrome and place the handle; this supplies the List, `onMove`
/// plumbing, each row's moves (`label` names the row for VoiceOver and the announcement) and the
/// handle's focus, which stays on a row after it moves. Every move, whatever its source, goes
/// through `onMove`, whose destination counts before the row is removed. A keyboard or VoiceOver
/// move announces "<label>, n of m"; a drag says nothing. Prefer composing rows here over a
/// monolithic metadata editor component.
///
/// Heights are measured from the rows so multi-line values and narrow
/// windows grow the list instead of clipping with a guessed frame.
/// While `freezesHeight` is true (inline edit), preference updates are
/// ignored so the List does not rebuild and steal TextField focus.
struct PVReorderableList<Item: Identifiable, Row: View>: View {
    private let items: [Item]
    private let label: (Item) -> String
    private let onMove: (IndexSet, Int) -> Void
    private let freezesHeight: Bool
    private let row: (Item) -> Row

    @State private var rowHeights: [AnyHashable: CGFloat] = [:]
    @State private var lockedHeight: CGFloat?
    @FocusState private var focusedHandle: Item.ID?

    init(
        items: [Item],
        label: @escaping (Item) -> String,
        freezesHeight: Bool = false,
        onMove: @escaping (IndexSet, Int) -> Void,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
        self.label = label
        self.freezesHeight = freezesHeight
        self.onMove = onMove
        self.row = row
    }

    private var measuredHeight: CGFloat {
        let sum = items.reduce(CGFloat(0)) { partial, item in
            partial + (rowHeights[AnyHashable(item.id)] ?? 44)
        }
        return max(sum, 1)
    }

    private var contentHeight: CGFloat {
        lockedHeight ?? measuredHeight
    }

    /// The one-place moves of `item`'s row; nil for an item the list no longer holds. A move runs
    /// `onMove`, announces the new place, and puts focus back on the row's handle once the row has
    /// been rebuilt.
    private func moves(for item: Item) -> PVReorderRowMoves? {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return nil }
        let name = label(item)
        let count = items.count
        let id = item.id
        func move(_ delta: Int) -> (@MainActor () -> Void)? {
            guard let (source, destination) = PVListKeyboard.reorderOffsets(index: index, delta: delta, count: count)
            else { return nil }
            return {
                onMove(source, destination)
                AccessibilityAnnouncement.post(
                    L10n.DesignSystem.reorderMoved(label: name, position: index + delta + 1, count: count)
                )
                DispatchQueue.main.async { focusedHandle = id }
            }
        }
        return PVReorderRowMoves(
            label: name,
            focus: PVFieldFocus($focusedHandle, equals: id),
            moveUp: move(-1),
            moveDown: move(1)
        )
    }

    var body: some View {
        List {
            ForEach(items) { item in
                row(item)
                    .environment(\.pvReorderRowMoves, moves(for: item))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .overlay {
                        GeometryReader { proxy in
                            Color.clear.preference(
                                key: PVReorderRowHeightsKey.self,
                                value: [AnyHashable(item.id): proxy.size.height]
                            )
                        }
                        .allowsHitTesting(false)
                    }
            }
            .onMove(perform: onMove)
        }
        .listStyle(.plain)
        // The table is not a Tab stop of its own (it was an unseen one, and Tab never went into its
        // rows): each row's grip and controls are the stops.
        .focusable(false)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 1)
        .frame(height: contentHeight)
        .scrollDisabled(true)
        .onChange(of: freezesHeight) { _, frozen in
            if frozen {
                lockedHeight = measuredHeight
            } else {
                lockedHeight = nil
            }
        }
        .onPreferenceChange(PVReorderRowHeightsKey.self) { values in
            let next = Dictionary(uniqueKeysWithValues: items.compactMap { item -> (AnyHashable, CGFloat)? in
                let key = AnyHashable(item.id)
                guard let height = values[key] else { return nil }
                return (key, height)
            })
            if freezesHeight {
                // Allow one-way growth so the edit chrome is not clipped, but
                // ignore shrink/noise updates that would rebuild the List and
                // drop TextField focus mid-keystroke.
                let nextSum = max(next.values.reduce(CGFloat(0), +), 1)
                let current = lockedHeight ?? measuredHeight
                if nextSum > current + 0.5 {
                    rowHeights = next
                    lockedHeight = nextSum
                }
                return
            }
            if next != rowHeights {
                rowHeights = next
            }
        }
    }
}
