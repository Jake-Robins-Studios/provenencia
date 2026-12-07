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
        #expect(card.hitMap.regions[EvidenceBridgeCard.editCitationActionID] == card.editCitationIcon)
    }

    @Test func uncitedBridgeHasQuietAdd() {
        let card = layout(placedBridge(cited: false))
        #expect(card.rows.isEmpty)
        #expect(card.stackFill == nil)
        #expect(card.add.part.isQuiet)
        #expect(card.add.part.height == 26)
        #expect(card.size.height == card.add.origin.y + 26 + EvidenceBridgeCardLayout.paddingTop)
        // The citation pencil sits one icon column left of the edge.
        #expect(card.editCitationIcon.maxX == card.size.width - EvidenceBridgeCardLayout.paddingX - 18)
    }

    @Test func restackingMovesThePartsBelow() {
        let card = layout(placedBridge(extraRows: 2))
        var rows = card.rows.map(\.part)
        rows[0].height += 20
        let grown = card.restacked(rows: rows, add: card.add.part)
        #expect(abs(grown.rows[1].origin.y - (card.rows[1].origin.y + 20)) < 1e-9)
        #expect(abs(grown.add.origin.y - (card.add.origin.y + 20)) < 1e-9)
        #expect(abs(grown.size.height - (card.size.height + 20)) < 1e-9)

        var add = card.add.part
        add.height += 20
        let taller = card.restacked(rows: card.rows.map(\.part), add: add)
        #expect(taller.rows == card.rows)
        #expect(abs(taller.size.height - (card.size.height + 20)) < 1e-9)
        #expect(card.restacked(rows: card.rows.map(\.part), add: card.add.part) == card)
    }
}
