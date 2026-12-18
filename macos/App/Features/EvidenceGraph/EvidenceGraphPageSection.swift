import Foundation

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
