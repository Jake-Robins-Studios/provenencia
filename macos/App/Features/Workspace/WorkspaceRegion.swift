import AppKit
import SwiftUI

/// The window's three keyboard regions, in the order Next Region (⌃`) visits them.
enum WorkspaceRegion: String, CaseIterable {
    case navigation, toolbar, page

    /// Which way a region move goes.
    enum Step {
        case next, previous
    }

    /// The name VoiceOver reads for the region's group and speaks when a move lands in it.
    var label: LocalizedStringResource {
        switch self {
        case .navigation: L10n.Workspace.regionNavigation
        case .toolbar: L10n.Workspace.regionToolbar
        case .page: L10n.Workspace.regionPage
        }
    }

    /// The regions a move tries, in order: the other two, starting with the one `step` points at
    /// and wrapping round. From no region, all three, from the first (`.next`) or the last
    /// (`.previous`).
    static func candidates(from current: WorkspaceRegion?, step: Step) -> [WorkspaceRegion] {
        let ordered = step == .next ? allCases : allCases.reversed()
        guard let current, let index = ordered.firstIndex(of: current) else { return ordered }
        return (1..<ordered.count).map { ordered[(index + $0) % ordered.count] }
    }

    /// One stop a move tries: a region's entry mark at one rank.
    struct Attempt: Equatable {
        let region: WorkspaceRegion
        let rank: Int
    }

    /// What a move tries, in order: each of `candidates(from:step:)` at every rank of
    /// `PVRegionEntry.ranks`, so a region whose stops all refuse is passed over.
    static func attempts(from current: WorkspaceRegion?, step: Step) -> [Attempt] {
        candidates(from: current, step: step).flatMap { region in
            PVRegionEntry.ranks.map { Attempt(region: region, rank: $0) }
        }
    }

    /// The region that holds the keyboard: the region view that set the focused value, else the
    /// page when an AppKit view (a text area, the graph's cards) is the window's first responder,
    /// else none.
    static func holding(focused: WorkspaceRegion?, appKitResponder: Bool) -> WorkspaceRegion? {
        focused ?? (appKitResponder ? .page : nil)
    }

    /// Whether the key window's first responder is an AppKit view other than the window's own
    /// content view.
    @MainActor
    static var keyWindowHasAppKitResponder: Bool {
        guard let window = NSApp.keyWindow, let responder = window.firstResponder as? NSView else { return false }
        return responder !== window.contentView
    }
}

private struct WorkspaceRegionKey: FocusedValueKey {
    typealias Value = WorkspaceRegion
}

extension FocusedValues {
    /// The window region the keyboard is in, set by `workspaceRegion(_:)`.
    var workspaceRegion: WorkspaceRegion? {
        get { self[WorkspaceRegionKey.self] }
        set { self[WorkspaceRegionKey.self] = newValue }
    }
}

extension PVRegionEntry {
    /// The toolbar's search field, which Focus Search (⌘K) lands on.
    static let searchField = PVRegionEntry(region: WorkspaceRegion.toolbar.rawValue, rank: 2)
}

private struct WorkspaceRegionModifier: ViewModifier {
    let region: WorkspaceRegion

    func body(content: Content) -> some View {
        content
            .pvFocusRegion(region.label)
            .focusedValue(\.workspaceRegion, region)
            .environment(\.pvRegionEntryRegion, region.rawValue)
    }
}

extension View {
    /// Makes this view one of the window's keyboard regions: a named region that reports itself as
    /// the region holding the keyboard and takes the navigator's moves into its marked entry stops
    /// (`pvRegionEntry(rank:)`).
    func workspaceRegion(_ region: WorkspaceRegion) -> some View {
        modifier(WorkspaceRegionModifier(region: region))
    }

    /// Moves the keyboard between the window's regions when the View menu asks (Next Region,
    /// Previous Region, Focus Search), and speaks the region reached. Applied once, on `WorkspaceView`.
    func workspaceRegionNavigator() -> some View {
        modifier(WorkspaceRegionNavigator())
    }
}

private struct WorkspaceRegionNavigator: ViewModifier {
    @Environment(WorkspaceRegionCoordinator.self) private var coordinator
    @Environment(WorkspaceLeaveCheck.self) private var leaveCheck
    @FocusedValue(\.workspaceRegion) private var focusedValue
    /// The entry stop a move wrote; the kit's focus points bind it (`pvRegionEntryFocus`).
    @FocusState private var entry: PVRegionEntry?
    /// `focusedValue`, read live by the claim's closures (a captured `@FocusedValue` is not).
    @State private var focusedRegion: WorkspaceRegion?
    /// The generation of the walk in progress; a newer request replaces it.
    @State private var walkGeneration: Int?
    /// The stop the move in flight is writing (`pvRegionEntryMove`); nil once it settles.
    @State private var moving: PVRegionEntry?

    func body(content: Content) -> some View {
        content
            .environment(\.pvRegionEntryFocus, $entry)
            .environment(\.pvRegionEntryMove, moving)
            .onChange(of: focusedValue, initial: true) { _, region in focusedRegion = region }
            .onChange(of: coordinator.request) { _, request in
                guard let request else { return }
                begin(request)
            }
    }

    private func begin(_ request: WorkspaceRegionCoordinator.Request) {
        switch request.move {
        case .entry(let stop):
            // A newer request ends the walk in progress.
            walkGeneration = nil
            // Published a turn before the write, so the stop reads it when the keyboard arrives.
            moving = stop
            let binding = $entry
            FocusClaim.claim(
                write: { binding.wrappedValue = stop },
                isDone: { binding.wrappedValue == stop },
                settled: { _ in
                    if moving == stop { moving = nil }
                }
            )
        case .step(let step):
            walkGeneration = request.generation
            guard !leaveCheck.showsSheet else {
                walkGeneration = nil
                moving = nil
                return
            }
            let from = WorkspaceRegion.holding(
                focused: focusedRegion,
                appKitResponder: WorkspaceRegion.keyWindowHasAppKitResponder
            )
            advance(WorkspaceRegion.attempts(from: from, step: step)[...], generation: request.generation)
        }
    }

    /// Tries the first of `rest`: writes its entry stop. A stop that does not take the keyboard
    /// (none marked on screen, one disabled, a button with keyboard navigation off) leaves the
    /// keyboard where it was, and the next attempt follows. After the last, nothing changes and
    /// nothing is spoken.
    private func advance(_ rest: ArraySlice<WorkspaceRegion.Attempt>, generation: Int) {
        guard walkGeneration == generation else { return }
        guard let attempt = rest.first else {
            walkGeneration = nil
            moving = nil
            return
        }
        let stop = PVRegionEntry(region: attempt.region.rawValue, rank: attempt.rank)
        // Published a turn before the write, so the stop reads it when the keyboard arrives.
        moving = stop
        let binding = $entry
        FocusClaim.claim(
            write: { binding.wrappedValue = stop },
            isDone: {
                WorkspaceRegion.holding(
                    focused: focusedRegion,
                    appKitResponder: WorkspaceRegion.keyWindowHasAppKitResponder
                ) == attempt.region
            },
            settled: { reached in
                guard walkGeneration == generation else { return }
                if reached {
                    walkGeneration = nil
                    moving = nil
                    AccessibilityAnnouncement.post(L10n.string(attempt.region.label))
                } else {
                    advance(rest.dropFirst(), generation: generation)
                }
            }
        )
    }
}
