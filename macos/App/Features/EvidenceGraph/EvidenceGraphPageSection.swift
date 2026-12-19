import AppKit
import SwiftUI

/// The Evidence graph page's keyboard sections, in the order Control-Tab walks them: the cards, the
/// add-card toolbar (the floating palette) and the Citations panel. Not `WorkspaceRegion`, whose
/// `.toolbar` is the window's: these are the page's own parts.
enum EvidenceGraphPageSection: Equatable, CaseIterable {
    case cards
    case palette
    case citations

    /// The section one step from `section`, wrapping. The Citations panel is passed over while the
    /// graph has no Citations panel (`hasCitations` false: no linked Artifact).
    static func stepped(from section: Self, _ step: GraphCanvasFocus.Step, hasCitations: Bool) -> Self {
        let all = allCases
        var index = all.firstIndex(of: section) ?? 0
        for _ in all.indices {
            index = GraphCanvasFocus.wrapped(index, step, count: all.count)
            if all[index] != .citations || hasCitations { return all[index] }
        }
        return section
    }
}

/// A move to another section, as the model asks for it and the view carries it out. `arrival` is the
/// direction the keys came from, so a move into the cards lands as Tab or Shift-Tab does; `generation`
/// makes the same move twice in a row a new request.
struct EvidenceGraphSectionRequest: Equatable {
    var section: EvidenceGraphPageSection
    var arrival: GraphCanvasFocus.Step
    var generation: Int
}

/// What the Graph menu's Next and Previous Section (⌃Tab, ⌃⇧Tab) do, published by the graph's cards
/// page as a focused scene value: the items are on only while that page shows.
///
/// One object for the page's life, so publishing it never changes what the menu reads: a value made
/// anew on each render changes the focused values, which re-renders every view that reads one, which
/// publishes again. The facts a move needs are filled in by `EvidenceGraphMoveInputs` as they change
/// and read here when the menu item runs.
@MainActor
final class EvidenceGraphSectionMove {
    var model: EvidenceGraphModel?
    var leaveCheck: WorkspaceLeaveCheck?
    /// The float (toolbar or Citations) that holds the keyboard, which the floats publish.
    var floatSection: EvidenceGraphPageSection?
    /// The window region holding the keyboard.
    var focusedRegion: WorkspaceRegion?

    func move(_ step: GraphCanvasFocus.Step) {
        model?.moveSectionFromMenu(
            step,
            floatSection: floatSection,
            keyboardNavigation: NSApp.isFullKeyboardAccessEnabled,
            sheetUp: leaveCheck?.showsSheet ?? false,
            pageHoldsKeys: WorkspaceRegion.holding(
                focused: focusedRegion, appKitResponder: WorkspaceRegion.keyWindowHasAppKitResponder
            ) == .page,
            leaveByKeyLoop: { step in
                if step == .next {
                    NSApp.keyWindow?.selectNextKeyView(nil)
                } else {
                    NSApp.keyWindow?.selectPreviousKeyView(nil)
                }
            }
        )
    }
}

/// Reads the focused values and the leave check the menu's move needs, and hands them to it. Its own
/// view, so a change of focus re-renders this and not the page.
struct EvidenceGraphMoveInputs: View {
    let move: EvidenceGraphSectionMove
    let model: EvidenceGraphModel
    @FocusedValue(\.evidenceGraphFloatSection) private var floatSection
    @FocusedValue(\.workspaceRegion) private var region
    @Environment(WorkspaceLeaveCheck.self) private var leaveCheck: WorkspaceLeaveCheck?

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onChange(of: floatSection, initial: true) { _, section in move.floatSection = section }
            .onChange(of: region, initial: true) { _, region in move.focusedRegion = region }
            .onChange(of: leaveCheck.map(ObjectIdentifier.init), initial: true) { _, _ in move.leaveCheck = leaveCheck }
            .onAppear { move.model = model }
    }
}

private struct EvidenceGraphSectionMoveKey: FocusedValueKey {
    typealias Value = EvidenceGraphSectionMove
}

private struct EvidenceGraphFloatSectionKey: FocusedValueKey {
    typealias Value = EvidenceGraphPageSection
}

extension FocusedValues {
    /// The section move of the Evidence graph's cards page; nil on any other page.
    var evidenceGraphSectionMove: EvidenceGraphSectionMove? {
        get { self[EvidenceGraphSectionMoveKey.self] }
        set { self[EvidenceGraphSectionMoveKey.self] = newValue }
    }

    /// The floating section (the toolbar or the Citations panel) the keyboard is inside.
    var evidenceGraphFloatSection: EvidenceGraphPageSection? {
        get { self[EvidenceGraphFloatSectionKey.self] }
        set { self[EvidenceGraphFloatSectionKey.self] = newValue }
    }
}
