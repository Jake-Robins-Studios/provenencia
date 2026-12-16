import AppKit
import Testing
@testable import Provenencia

/// A bridge card's layout is a function of its content and width, with no view.
@Suite
@MainActor
struct EvidenceBridgeCardLayoutTests {
    private func layout(_ placed: EvidenceGraphPlacedBridge, openRow: EvidenceCardOpenRow? = nil) -> EvidenceBridgeCardLayout {
        EvidenceBridgeCardLayout(
            placed: placed, summary: "James Robins witnessed the marriage", orders: NameFormatOrders(), openRow: openRow
        )
    }

    /// A connection's card has no Edit and no pencil: its term changes from its sentence's menu, and its
    /// sentence runs the card's width.
    @Test func aConnectionCardHasNoEditOrPencil() {
        let card = layout(placedBridge(extraRows: 2))
        #expect(card.rows.count == 2)
        #expect(card.rows[0].origin.y == card.body.rect.maxY + EvidenceBridgeCardLayout.bodyGap + 1)
        #expect(card.rows[1].origin.y == card.rows[0].origin.y + card.rows[0].part.height + 1)
        let add = card.add!
        #expect(add.origin.y == card.rows[1].origin.y + card.rows[1].part.height + 1)
        #expect(card.size.height == add.origin.y + add.part.height)
        #expect(card.header.part.height == EvidenceBridgeCardLayout.headerHeightCited)
        #expect(card.header.part.editHit == nil)
        #expect(card.header.part.editIcon == nil)
        #expect(card.hitMap.regions["edit"] == nil)
        #expect(card.hitMap.regions["editCitation"] == nil)
        #expect(card.hitMap.regions[EvidenceBridgeCard.deleteActionID] != nil)
        #expect(card.body.rect.width == card.size.width - 2 * EvidenceBridgeCardLayout.paddingX)
    }

    @Test func restackedRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedBridge(extraRows: 2))
        let grown = card.restacked(rows: [card.rows[0].part.grown(by: 20), card.rows[1].part], add: card.add!.part)
        let first = grown.rows[0]
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: first.part.observationID)])
        #expect(hit.height == first.part.height)
        #expect(hit.maxY == grown.rows[1].origin.y - 1)
    }

    @Test func restackedAddRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedBridge(extraRows: 2))
        let grown = card.restacked(rows: card.rows.map(\.part), add: card.add!.part.grown(by: 20))
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.addPropertyActionID])
        #expect(hit.height == grown.add!.part.height)
        #expect(grown.size.height == grown.add!.origin.y + grown.add!.part.height)
    }

    @Test func uncitedBridgeHasQuietAdd() {
        let card = layout(placedBridge(cited: false))
        #expect(card.rows.isEmpty)
        #expect(card.stackFill == nil)
        #expect(card.add!.part.addRow?.isQuiet == true)
        #expect(card.add!.part.height == 26)
        #expect(card.size.height == card.add!.origin.y + 26 + EvidenceBridgeCardLayout.paddingTop)
    }

    @Test func restackingMovesThePartsBelow() {
        let card = layout(placedBridge(extraRows: 2))
        var rows = card.rows.map(\.part)
        rows[0] = rows[0].grown(by: 20)
        let grown = card.restacked(rows: rows, add: card.add!.part)
        #expect(abs(grown.rows[1].origin.y - (card.rows[1].origin.y + 20)) < 1e-9)
        #expect(abs(grown.add!.origin.y - (card.add!.origin.y + 20)) < 1e-9)
        #expect(abs(grown.size.height - (card.size.height + 20)) < 1e-9)

        let add = card.add!.part.grown(by: 20)
        let taller = card.restacked(rows: card.rows.map(\.part), add: add)
        #expect(taller.rows == card.rows)
        #expect(abs(taller.size.height - (card.size.height + 20)) < 1e-9)
        #expect(card.restacked(rows: card.rows.map(\.part), add: card.add!.part) == card)
    }

    @Test func openSlotTakesTheAddPlace() {
        let card = layout(placedBridge(extraRows: 2))
        let open = card.restacked(
            rows: card.rows.map(\.part),
            add: .open(EvidenceCardOpenRowLayout(step: .property, width: card.size.width, paddingX: EvidenceBridgeCardLayout.paddingX))
        )
        #expect(open.add!.origin == card.add!.origin)
        #expect(open.add!.part.addRow == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] == nil)
        #expect(open.size.height == open.add!.origin.y + EvidenceCardOpenRowLayout.height)
    }

    /// The open row takes Add property's place, or the place of the row it edits, with no Add property after it.
    @Test func openRowTakesTheAddOrTheRowsSlot() throws {
        let placed = placedBridge(extraRows: 3)
        let rest = layout(placed)
        let adding = layout(placed, openRow: EvidenceCardOpenRow(step: .property, propertyLabel: "", error: nil, isSaving: false))
        #expect(try #require(adding.openRow).origin == rest.add!.origin)
        #expect(adding.add?.part.addRow == nil)
        #expect(rest.openRow == nil)

        let editing = layout(placed, openRow: EvidenceCardOpenRow(
            step: .value, propertyLabel: "Prop 1", error: nil, isSaving: false, observationID: "o1"
        ))
        #expect(try #require(editing.openRow).origin == editing.slots[1].origin)
        #expect(editing.add == nil)
        #expect(editing.rows.count == 2)
        #expect(editing.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] == nil)
        #expect(editing.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: "o1")] == nil)
        #expect(editing.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: "o0")] != nil)
    }
}
