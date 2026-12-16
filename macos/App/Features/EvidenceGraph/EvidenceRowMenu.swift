import CoreGraphics

/// The right-click menu of a saved row or of a connection's sentence on a card: what it is on and
/// where it opened. ``EvidenceGraphModel/rowMenu`` holds it while open; ``EvidenceGraphView``
/// presents it with `.pvActionMenu`, and its card paints the target as targeted.
@MainActor
struct EvidenceRowMenu: Equatable {
    /// What the menu is on: a saved row, or a cited bridge's sentence. A sentence lists Edit (its term) only
    /// when the bridge's rule has a term.
    enum Target: Equatable {
        case row(observationID: String)
        case sentence(editsTerm: Bool)
    }

    var subjectID: String
    var target: Target
    /// Where the menu opened, in the canvas scroll view's top-left coordinates.
    var origin: CGPoint

    /// The menu's items: a row's are Edit, Move to Citation… then Delete…; a sentence's are Edit (its term, when
    /// its rule has one) then Move to Citation…. Each runs the card action that does it, so a row's menu, its double-click and
    /// the shortcuts share the one action table (`performCardAction`).
    static func items(target: Target, run: @escaping (String) -> Void) -> [PVActionMenuItem] {
        switch target {
        case .row(let observationID):
            [
                PVActionMenuItem(
                    title: L10n.EvidenceGraph.rowMenuEdit,
                    accessibilityIdentifier: "evidenceGraph.rowMenu.edit",
                    action: { run(EvidenceSubjectCard.editPropertyActionID(observationID: observationID)) }
                ),
                PVActionMenuItem(
                    title: L10n.EvidenceGraph.rowMenuMove,
                    accessibilityIdentifier: "evidenceGraph.rowMenu.move",
                    action: { run(EvidenceSubjectCard.movePropertyActionID(observationID: observationID)) }
                ),
                PVActionMenuItem(
                    title: L10n.EvidenceGraph.rowMenuDelete,
                    accessibilityIdentifier: "evidenceGraph.rowMenu.delete",
                    action: { run(EvidenceSubjectCard.deletePropertyActionID(observationID: observationID)) }
                ),
            ]
        case .sentence(let editsTerm):
            sentenceItems(editsTerm: editsTerm, run: run)
        }
    }

    private static func sentenceItems(editsTerm: Bool, run: @escaping (String) -> Void) -> [PVActionMenuItem] {
        var items: [PVActionMenuItem] = []
        if editsTerm {
            items.append(PVActionMenuItem(
                title: L10n.EvidenceGraph.rowMenuEdit,
                accessibilityIdentifier: "evidenceGraph.rowMenu.edit",
                action: { run(EvidenceBridgeCard.editTermActionID) }
            ))
        }
        items.append(PVActionMenuItem(
            title: L10n.EvidenceGraph.rowMenuMove,
            accessibilityIdentifier: "evidenceGraph.rowMenu.move",
            action: { run(EvidenceBridgeCard.moveSentenceActionID) }
        ))
        return items
    }

    /// The target's action id when the menu is on card `cardID`: the one the card paints as targeted.
    func targetedActionID(onCard cardID: String) -> String? {
        guard subjectID == cardID else { return nil }
        switch target {
        case .row(let observationID): return EvidenceSubjectCard.editPropertyActionID(observationID: observationID)
        case .sentence: return EvidenceBridgeCard.sentenceActionID
        }
    }
}
