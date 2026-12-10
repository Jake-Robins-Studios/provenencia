import AppKit
import Testing
@testable import Provenencia

/// A bridge card's layout is a function of its content and width, with no view.
@Suite
@MainActor
struct EvidenceBridgeCardLayoutTests {
    private func layout(_ placed: EvidenceGraphPlacedBridge) -> EvidenceBridgeCardLayout {
        EvidenceBridgeCardLayout(placed: placed, summary: "James Robins witnessed the marriage", orders: NameFormatOrders())
    }

    @Test func citedBridgeRowsAndCitationIcon() {
        let card = layout(placedBridge(extraRows: 2))
        #expect(card.rows.count == 2)
        #expect(card.rows[0].origin.y == card.body.rect.maxY + EvidenceBridgeCardLayout.bodyGap + 1)
        #expect(card.rows[1].origin.y == card.rows[0].origin.y + card.rows[0].part.height + 1)
        #expect(card.add.origin.y == card.rows[1].origin.y + card.rows[1].part.height + 1)
        #expect(card.size.height == card.add.origin.y + card.add.part.height)
        #expect(card.editCitationIcon.size == CGSize(width: 12, height: 12))
        #expect(card.editCitationIcon.maxX == card.size.width - EvidenceBridgeCardLayout.paddingX)
        #expect(card.header.part.height == EvidenceBridgeCardLayout.headerHeightCited)
        let hit = card.hitMap.regions[EvidenceBridgeCard.editCitationActionID]
        #expect(hit == card.editCitationHit)
        #expect(hit?.size == CGSize(width: EvidenceCardHeaderLayout.hitSize, height: EvidenceCardHeaderLayout.hitSize))
        #expect(hit?.midX == card.editCitationIcon.midX && hit?.midY == card.editCitationIcon.midY)
    }

    @Test func restackedRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedBridge(extraRows: 2))
        let grown = card.restacked(rows: [card.rows[0].part.grown(by: 20), card.rows[1].part], add: card.add.part)
        let first = grown.rows[0]
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: first.part.observationID)])
        #expect(hit.height == first.part.height)
        #expect(hit.maxY == grown.rows[1].origin.y - 1)
    }

    @Test func restackedAddRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedBridge(extraRows: 2))
        let grown = card.restacked(rows: card.rows.map(\.part), add: card.add.part.grown(by: 20))
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.addPropertyActionID])
        #expect(hit.height == grown.add.part.height)
        #expect(grown.size.height == grown.add.origin.y + grown.add.part.height)
    }

    @Test func uncitedBridgeHasQuietAdd() {
        let card = layout(placedBridge(cited: false))
        #expect(card.rows.isEmpty)
        #expect(card.stackFill == nil)
        #expect(card.add.part.addRow?.isQuiet == true)
        #expect(card.add.part.height == 26)
        #expect(card.size.height == card.add.origin.y + 26 + EvidenceBridgeCardLayout.paddingTop)
        // The citation pencil sits one icon column left of the edge.
        #expect(card.editCitationIcon.maxX == card.size.width - EvidenceBridgeCardLayout.paddingX - 18)
    }

    @Test func restackingMovesThePartsBelow() {
        let card = layout(placedBridge(extraRows: 2))
        var rows = card.rows.map(\.part)
        rows[0] = rows[0].grown(by: 20)
        let grown = card.restacked(rows: rows, add: card.add.part)
        #expect(abs(grown.rows[1].origin.y - (card.rows[1].origin.y + 20)) < 1e-9)
        #expect(abs(grown.add.origin.y - (card.add.origin.y + 20)) < 1e-9)
        #expect(abs(grown.size.height - (card.size.height + 20)) < 1e-9)

        let add = card.add.part.grown(by: 20)
        let taller = card.restacked(rows: card.rows.map(\.part), add: add)
        #expect(taller.rows == card.rows)
        #expect(abs(taller.size.height - (card.size.height + 20)) < 1e-9)
        #expect(card.restacked(rows: card.rows.map(\.part), add: card.add.part) == card)
    }

    @Test func openSlotTakesTheAddPlace() {
        let card = layout(placedBridge(extraRows: 2))
        let open = card.restacked(
            rows: card.rows.map(\.part),
            add: .open(EvidenceCardOpenRowLayout(step: .property, width: card.size.width, paddingX: EvidenceBridgeCardLayout.paddingX))
        )
        #expect(open.add.origin == card.add.origin)
        #expect(open.add.part.addRow == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] == nil)
        #expect(open.size.height == open.add.origin.y + EvidenceCardOpenRowLayout.height)
    }
}
