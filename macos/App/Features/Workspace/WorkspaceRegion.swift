import AppKit
import SwiftUI

/// The window's three keyboard regions, in the order Next Region (⌃`) visits them.
enum WorkspaceRegion: CaseIterable {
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

/// The focus namespace of each region, declared by the navigator and read by each region's modifier.
struct WorkspaceRegionScopes {
    let navigation: Namespace.ID
    let toolbar: Namespace.ID
    let page: Namespace.ID

    subscript(region: WorkspaceRegion) -> Namespace.ID {
        switch region {
        case .navigation: navigation
        case .toolbar: toolbar
        case .page: page
        }
    }
}

private struct WorkspaceRegionScopesKey: EnvironmentKey {
    static let defaultValue: WorkspaceRegionScopes? = nil
}

extension EnvironmentValues {
    var workspaceRegionScopes: WorkspaceRegionScopes? {
        get { self[WorkspaceRegionScopesKey.self] }
        set { self[WorkspaceRegionScopesKey.self] = newValue }
    }
}

private struct WorkspaceRegionModifier: ViewModifier {
    @Environment(\.workspaceRegionScopes) private var scopes
    let region: WorkspaceRegion

    func body(content: Content) -> some View {
        let named = content
            .pvFocusRegion(region.label)
            .focusedValue(\.workspaceRegion, region)
        if let scopes {
            named.focusScope(scopes[region])
        } else {
            named
        }
    }
}

extension View {
    /// Makes this view one of the window's keyboard regions: a named region that reports itself as
    /// the region holding the keyboard and takes the navigator's moves into its first stop.
    func workspaceRegion(_ region: WorkspaceRegion) -> some View {
        modifier(WorkspaceRegionModifier(region: region))
    }

    /// Moves the keyboard between the window's regions when the View menu asks (Next Region,
    /// Previous Region), and speaks the region reached. Applied once, on `WorkspaceView`.
    func workspaceRegionNavigator() -> some View {
        modifier(WorkspaceRegionNavigator())
    }
}

private struct WorkspaceRegionNavigator: ViewModifier {
    @Namespace private var navigationScope
    @Namespace private var toolbarScope
    @Namespace private var pageScope
    @Environment(\.resetFocus) private var resetFocus
    @Environment(WorkspaceRegionCoordinator.self) private var coordinator
    @Environment(WorkspaceLeaveCheck.self) private var leaveCheck
    @FocusedValue(\.workspaceRegion) private var focusedValue
    /// `focusedValue`, read live by the claim's closures (a captured `@FocusedValue` is not).
    @State private var focusedRegion: WorkspaceRegion?
    /// The generation of the walk in progress; a newer request replaces it.
    @State private var walkGeneration: Int?

    private var scopes: WorkspaceRegionScopes {
        WorkspaceRegionScopes(navigation: navigationScope, toolbar: toolbarScope, page: pageScope)
    }

    func body(content: Content) -> some View {
        content
            .environment(\.workspaceRegionScopes, scopes)
            .onChange(of: focusedValue, initial: true) { _, region in focusedRegion = region }
            .onChange(of: coordinator.request) { _, request in
                guard let request else { return }
                begin(request)
            }
    }

    private func begin(_ request: WorkspaceRegionCoordinator.Request) {
        walkGeneration = request.generation
        guard !leaveCheck.showsSheet else {
            walkGeneration = nil
            return
        }
        let from = WorkspaceRegion.holding(
            focused: focusedRegion,
            appKitResponder: WorkspaceRegion.keyWindowHasAppKitResponder
        )
        advance(WorkspaceRegion.candidates(from: from, step: request.step)[...], generation: request.generation)
    }

    /// Tries the first of `rest`; one that does not take the keyboard is passed over for the next.
    /// After the last, nothing changes and nothing is spoken.
    private func advance(_ rest: ArraySlice<WorkspaceRegion>, generation: Int) {
        guard walkGeneration == generation else { return }
        guard let target = rest.first else {
            walkGeneration = nil
            return
        }
        let scopes = scopes
        FocusClaim.claim(
            write: { resetFocus(in: scopes[target]) },
            isDone: {
                WorkspaceRegion.holding(
                    focused: focusedRegion,
                    appKitResponder: WorkspaceRegion.keyWindowHasAppKitResponder
                ) == target
            },
            settled: { reached in
                guard walkGeneration == generation else { return }
                if reached {
                    walkGeneration = nil
                    AccessibilityAnnouncement.post(L10n.string(target.label))
                } else {
                    advance(rest.dropFirst(), generation: generation)
                }
            }
        )
    }
}
