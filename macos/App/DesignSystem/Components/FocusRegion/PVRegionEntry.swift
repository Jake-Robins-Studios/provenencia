import SwiftUI

/// One ranked stop a window region can be entered at. The region's host hands its `@FocusState`
/// down (`pvRegionEntryFocus`), a control marks itself with `pvRegionEntry(rank:)`, and the kit's
/// focus points bind the mark, so a write of the entry lands the keyboard on that control.
struct PVRegionEntry: Hashable {
    /// The region's id (`WorkspaceRegion.rawValue`).
    let region: String
    /// 0 is the stop a researcher starts at; the next ranks are the fallbacks.
    let rank: Int

    /// The ranks a region may mark, tried in order.
    static let ranks = 0 ..< 3

    /// Whether the keyboard reaching `focused` is a region move landing on this stop: the move in
    /// flight (`moving`, from `pvRegionEntryMove`) names it. A click, a Tab or AppKit's own
    /// fallback that reaches the stop with no move in flight is not a landing.
    func isLanded(focused: PVRegionEntry?, moving: PVRegionEntry?) -> Bool {
        moving == self && focused == self
    }
}

private struct PVRegionEntryFocusKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: FocusState<PVRegionEntry?>.Binding? = nil
}

private struct PVRegionEntryMoveKey: EnvironmentKey {
    static let defaultValue: PVRegionEntry? = nil
}

private struct PVRegionEntryRegionKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

private struct PVRegionEntryRankKey: EnvironmentKey {
    static let defaultValue: Int? = nil
}

extension EnvironmentValues {
    /// The region host's entry focus, written to land the keyboard on a marked stop.
    var pvRegionEntryFocus: FocusState<PVRegionEntry?>.Binding? {
        get { self[PVRegionEntryFocusKey.self] }
        set { self[PVRegionEntryFocusKey.self] = newValue }
    }

    /// The stop a region move is writing, from the turn before its write until it settles; nil
    /// with no move in flight. Only a landing it names brings its stop on screen.
    var pvRegionEntryMove: PVRegionEntry? {
        get { self[PVRegionEntryMoveKey.self] }
        set { self[PVRegionEntryMoveKey.self] = newValue }
    }

    /// The window region the view sits in, set by the region's modifier.
    var pvRegionEntryRegion: String? {
        get { self[PVRegionEntryRegionKey.self] }
        set { self[PVRegionEntryRegionKey.self] = newValue }
    }

    /// The rank `pvRegionEntry(rank:)` gave the control the next focus point reaches.
    var pvRegionEntryRank: Int? {
        get { self[PVRegionEntryRankKey.self] }
        set { self[PVRegionEntryRankKey.self] = newValue }
    }
}

private struct PVRegionEntryPoint: ViewModifier {
    @Environment(\.pvRegionEntryFocus) private var focus
    @Environment(\.pvRegionEntryRegion) private var region
    @Environment(\.pvRegionEntryRank) private var rank
    @Environment(\.pvRegionEntryMove) private var moving
    @State private var id = UUID()
    @State private var landings = 0

    /// The rank an unmarked point binds. No navigator writes it, and each point pairs it with its own
    /// region suffix, so no two views share a focus value and the structure never flips with the mark.
    private static let unmarkedRank = -1

    @ViewBuilder
    func body(content: Content) -> some View {
        if let focus, let region {
            let entry = PVRegionEntry(
                region: rank == nil ? region + "#" + id.uuidString : region,
                rank: rank ?? Self.unmarkedRank
            )
            content
                .environment(\.pvRegionEntryRank, nil)
                .focused(focus, equals: entry)
                // A region move's landing brings its stop on screen; with no scroll view this does
                // nothing. Focus that reaches the stop any other way leaves the scroll where it is.
                .pvShowsOnRequest(landings)
                .onChange(of: focus.wrappedValue) { _, new in
                    if entry.isLanded(focused: new, moving: moving) { landings += 1 }
                }
        } else {
            content
        }
    }
}

extension View {
    /// Marks this control as the region's entry stop at `rank` (0 the stop a researcher starts at,
    /// then the first that takes the keyboard with keyboard navigation off). Mark a control, never a
    /// container of two focus points, and one control per rank per page. A nil rank marks nothing.
    /// A kit composite a page may mark whole (`PVInlineEdit`, `PVTable`) takes the mark on its entry
    /// control only and clears it on every other part with `pvRegionEntry(rank: nil)`.
    /// It draws nothing: the stop shows the focus ring it already draws.
    func pvRegionEntry(rank: Int? = 0) -> some View {
        environment(\.pvRegionEntryRank, rank)
    }

    /// The kit's focus point for a region entry: a control that applies `.focused` or `.focusable`
    /// itself applies this beside it, so the mark above it can bind to the focusable inside. The
    /// mark is cleared for the point's content. With no mark, no region host or no region, the view as it was.
    func pvRegionEntryPoint() -> some View {
        modifier(PVRegionEntryPoint())
    }
}
