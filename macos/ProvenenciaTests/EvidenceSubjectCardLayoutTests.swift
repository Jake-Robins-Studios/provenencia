import AppKit
import Testing
@testable import Provenencia

/// A subject card's layout is a function of its content and width, with no view.
@Suite
@MainActor
struct EvidenceSubjectCardLayoutTests {
    private func layout(
        _ placed: EvidenceGraphPlacedSubject,
        connectingFrom: Bool = false
    ) -> EvidenceSubjectCardLayout {
        EvidenceSubjectCardLayout(placed: placed, connectingFrom: connectingFrom, orders: NameFormatOrders())
    }

    @Test func citedRowsStackOnHairlines() {
        let card = layout(placedSubject(rows: 3))
        #expect(card.rows.count == 3)
        for (previous, row) in zip(card.rows, card.rows.dropFirst()) {
            #expect(row.origin.y == previous.origin.y + previous.part.height + 1)
        }
        let last = card.rows[2]
        #expect(card.add!.origin.y == last.origin.y + last.part.height + 1)
        #expect(card.footer.origin.y == card.add!.origin.y + card.add!.part.height + 1)
        #expect(card.footer.origin.y + 36 == card.size.height)
        #expect(card.footerRule == nil)
        let fill = card.stackFill
        #expect(fill?.minY == card.rows[0].origin.y - 1)
        #expect(fill?.maxY == card.footer.origin.y)
    }

    @Test func promotingKeepsTheHeight() {
        let plain = layout(placedSubject(rows: 2))
        let promoted = layout(placedSubject(rows: 2, promoted: true))
        #expect(plain.size == promoted.size)
        #expect(plain.hitMap.regions[EvidenceSubjectCard.promoteActionID] != nil)
        #expect(promoted.hitMap.regions[EvidenceSubjectCard.openHandleActionID] != nil)
        #expect(promoted.hitMap.regions[EvidenceSubjectCard.unpromoteActionID] != nil)
    }

    @Test func uncitedCardHasQuietAddAndRule() throws {
        let card = layout(placedSubject(rows: 0, description: "Son, age 14, line 13"))
        #expect(card.description?.text == "Son, age 14, line 13")
        #expect(card.rows.isEmpty)
        #expect(card.stackFill == nil)
        #expect(card.add!.part.addRow?.isQuiet == true)
        #expect(card.add!.part.height == 26)
        let rule = try #require(card.footerRule)
        #expect(rule.height == 1)
        #expect(rule.maxY == card.footer.origin.y)
        #expect(card.footer.origin.y + 36 == card.size.height)
    }

    @Test func connectingLineReplacesDescription() throws {
        let placed = placedSubject(rows: 0, description: "Son, age 14, line 13")
        let resting = layout(placed)
        let connecting = layout(placed, connectingFrom: true)
        #expect(connecting.description == nil)
        let line = try #require(connecting.connectingLine)
        #expect(line.height == PVTextMetrics.fontLineHeight(PVFont.nsMono(size: 11)))
        let described = try #require(resting.description).rect.height
        #expect(abs(connecting.size.height - (resting.size.height + line.height - described)) < 1e-9)
    }

    @Test func restackingMovesThePartsBelow() {
        let card = layout(placedSubject(rows: 3))
        var rows = card.rows.map(\.part)
        rows[0] = rows[0].grown(by: 20)
        let grown = card.restacked(rows: rows, add: card.add!.part)
        #expect(grown.rows[0].origin == card.rows[0].origin)
        for index in 1..<3 {
            #expect(abs(grown.rows[index].origin.y - (card.rows[index].origin.y + 20)) < 1e-9)
        }
        #expect(abs(grown.add!.origin.y - (card.add!.origin.y + 20)) < 1e-9)
        #expect(abs(grown.footer.origin.y - (card.footer.origin.y + 20)) < 1e-9)
        #expect(abs(grown.size.height - (card.size.height + 20)) < 1e-9)

        let add = card.add!.part.grown(by: 20)
        let taller = card.restacked(rows: card.rows.map(\.part), add: add)
        #expect(taller.rows == card.rows)
        #expect(taller.add!.origin == card.add!.origin)
        #expect(abs(taller.footer.origin.y - (card.footer.origin.y + 20)) < 1e-9)
        #expect(abs(taller.size.height - (card.size.height + 20)) < 1e-9)
    }

    @Test func restackedRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedSubject(rows: 2))
        let grown = card.restacked(rows: [card.rows[0].part.grown(by: 20), card.rows[1].part], add: card.add!.part)
        let first = grown.rows[0]
        #expect(first.part.height == card.rows[0].part.height + 20)
        #expect(first.part.rect.height == first.part.height)
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: first.part.observationID)])
        #expect(hit.height == first.part.height)
        #expect(hit.maxY == grown.rows[1].origin.y - 1)
    }

    @Test func restackedAddRowPaintsAndHitsItsNewHeight() throws {
        let card = layout(placedSubject(rows: 2))
        let grown = card.restacked(rows: card.rows.map(\.part), add: card.add!.part.grown(by: 20))
        let hit = try #require(grown.hitMap.regions[EvidenceSubjectCard.addPropertyActionID])
        #expect(hit.height == grown.add!.part.height)
        #expect(hit.maxY == grown.footer.origin.y - 1)
    }

    @Test func restackingUnchangedPartsIsIdentity() {
        for placed in [placedSubject(rows: 3), placedSubject(rows: 0, description: "A line")] {
            let card = layout(placed)
            #expect(card.restacked(rows: card.rows.map(\.part), add: card.add!.part) == card)
        }
    }

    @Test func openRowTakesAddPropertysPlace() throws {
        let placed = placedSubject(rows: 2)
        let rest = EvidenceSubjectCardLayout(placed: placed, connectingFrom: false, orders: NameFormatOrders())
        let open = EvidenceSubjectCardLayout(
            placed: placed, connectingFrom: false, orders: NameFormatOrders(),
            openRow: EvidenceCardOpenRow(step: .property, propertyLabel: "", error: nil, isSaving: false)
        )
        let row = try #require(open.openRow)
        #expect(row.origin == rest.add!.origin)
        #expect(open.add?.part.addRow == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] == nil)
        #expect(open.footer.origin.y == row.origin.y + EvidenceCardOpenRowLayout.height + 1)
        #expect(open.size.height == open.footer.origin.y + open.footer.part.height)
        #expect(rest.openRow == nil)
        #expect(rest.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] != nil)
    }

    @Test func anEditedRowOpensInItsPlace() throws {
        var placed = placedSubject(rows: 3)
        placed.observations[1].valueText = String(repeating: "a long line of text ", count: 6)
        let rest = layout(placed)
        #expect(rest.rows[1].part.height == EvidenceCardRowLayout.twoLineHeight)
        let open = EvidenceSubjectCardLayout(
            placed: placed, connectingFrom: false, orders: NameFormatOrders(),
            openRow: EvidenceCardOpenRow(
                step: .value, propertyLabel: "Prop 1", error: nil, isSaving: false, observationID: "o1"
            )
        )
        guard case .open(let id, _) = open.slots[1].part else {
            Issue.record("slot 1 is not the open row")
            return
        }
        #expect(id == "o1")
        #expect(open.slots[1].part.height == EvidenceCardOpenRowLayout.height)
        let delta = EvidenceCardRowLayout.twoLineHeight - EvidenceCardOpenRowLayout.height
        #expect(open.slots[2].origin.y == rest.rows[2].origin.y - delta)
        #expect(open.add == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.addPropertyActionID] == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: "o1")] == nil)
        #expect(open.hitMap.regions[EvidenceSubjectCard.editPropertyActionID(observationID: "o0")] != nil)
        #expect(open.openRow?.origin == open.slots[1].origin)
        #expect(open.rows.count == 2)
        #expect(open.footer.origin.y == open.slots[2].origin.y + open.slots[2].part.height + 1)
        #expect(open.size.height == open.footer.origin.y + open.footer.part.height)

        // A one-line row opens with nothing under it moving.
        let openFirst = EvidenceSubjectCardLayout(
            placed: placed, connectingFrom: false, orders: NameFormatOrders(),
            openRow: EvidenceCardOpenRow(
                step: .value, propertyLabel: "Prop 0", error: nil, isSaving: false, observationID: "o0"
            )
        )
        #expect(rest.rows[0].part.height == EvidenceCardRowLayout.oneLineHeight)
        #expect(openFirst.slots[1].origin == rest.rows[1].origin)
    }

    @Test func anEditedRowKeepsItsPlaceInAConflictRun() {
        var placed = placedSubject(rows: 3)
        placed.observations[0].propertyKey = "birth"
        placed.observations[1].propertyKey = "birth"
        let open = EvidenceSubjectCardLayout(
            placed: placed, connectingFrom: false, orders: NameFormatOrders(),
            openRow: EvidenceCardOpenRow(
                step: .value, propertyLabel: "Prop 1", error: nil, isSaving: false, observationID: "o1"
            )
        )
        let runs = EvidenceCitedPropertyMarks.conflictRuns(in: placed.observations)
        #expect(runs == [0..<2])
        #expect(open.slots.count == placed.observations.count)
        #expect(open.slots[0].part.saved != nil)
        #expect(open.slots[1].part.saved == nil)
    }
}
