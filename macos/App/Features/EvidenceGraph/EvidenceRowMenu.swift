import CoreGraphics

/// The right-click menu of a saved row on a card: which row it is on and where it opened.
/// ``EvidenceGraphModel/rowMenu`` holds it while open; ``EvidenceGraphView`` presents it with
/// `.pvActionMenu`, and its card paints the row as targeted.
@MainActor
struct EvidenceRowMenu: Equatable {
    var subjectID: String
    var observationID: String
    /// Where the menu opened, in the canvas scroll view's top-left coordinates.
    var origin: CGPoint

    /// The menu's items, Edit then Delete. Each runs the card action that does it, so a row's menu,
    /// its double-click and the shortcuts share the one action table (`performCardAction`).
    static func items(
        subjectID: String,
        observationID: String,
        run: @escaping (String) -> Void
    ) -> [PVActionMenuItem] {
        [
            PVActionMenuItem(
                title: L10n.EvidenceGraph.rowMenuEdit,
                accessibilityIdentifier: "evidenceGraph.rowMenu.edit",
                action: { run(EvidenceSubjectCard.editPropertyActionID(observationID: observationID)) }
            ),
            PVActionMenuItem(
                title: L10n.EvidenceGraph.rowMenuDelete,
                accessibilityIdentifier: "evidenceGraph.rowMenu.delete",
                action: { run(EvidenceSubjectCard.deletePropertyActionID(observationID: observationID)) }
            ),
        ]
    }

    /// The row's action id when the menu is on card `cardID`: the one the card paints as targeted.
    func targetedActionID(onCard cardID: String) -> String? {
        subjectID == cardID ? EvidenceSubjectCard.editPropertyActionID(observationID: observationID) : nil
    }
}
