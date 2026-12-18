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
struct EvidenceGraphSectionMove {
    var move: (GraphCanvasFocus.Step) -> Void

    init(_ move: @escaping (GraphCanvasFocus.Step) -> Void) {
        self.move = move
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
