import CoreGraphics
import Testing
@testable import Provenencia

@Suite
struct EvidenceGraphPlacementTests {
    @Test func furthestCardOpensOnALargerDocument() {
        let packed = snapshot(
            subjects: [placedSubject(id: "edge", x: downtown(96), y: downtown(98))],
            bridges: []
        )
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: packed)
        )
        #expect(board.size.width == 4_800)
        #expect(board.size.height == 4_800)
        #expect(board.origin == EvidenceGraphCanvas.downtown.origin)
        let limit = EvidenceGraphPlacement.maxCell(on: board)
        #expect(limit.gridX > 196)
        #expect(limit.gridY > 198)
    }

    @Test func smallGraphStaysOnTheBaseDocument() {
        let snapshot = snapshot(subjects: [placedSubject(id: "p1", x: downtown(50), y: downtown(50))], bridges: [])
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(board == EvidenceGraphCanvas.downtown)
    }

    @Test func dragTowardTheEdgeGrowsBeforeTheDrop() {
        let snapshot = snapshot(subjects: [placedSubject(id: "p1", x: downtown(80), y: downtown(50))], bridges: [])
        let atRest = EvidenceGraphPlacement.contentSize(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(atRest == EvidenceGraphPlacement.contentSize)
        let dragged = EvidenceGraphPlacement.contentSize(
            fitting: EvidenceGraphPlacement.cardFrames(
                in: snapshot,
                dragOffsets: ["p1": CGSize(width: 700, height: 0)]
            )
        )
        #expect(dragged.width == EvidenceGraphPlacement.contentSize.width + EvidenceGraphPlacement.growthStep)
    }

    @Test func cardAtTheDowntownMinimumOpensOneStepIntoTheReserve() {
        let snapshot = snapshot(subjects: [placedSubject(id: "edge", x: downtown(4), y: downtown(50))], bridges: [])
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(board.origin.x == EvidenceGraphPlacement.originReserve - EvidenceGraphPlacement.growthStep)
        #expect(board.origin.y == EvidenceGraphPlacement.originReserve)
        #expect(board.size.width == EvidenceGraphPlacement.contentSize.width + EvidenceGraphPlacement.growthStep)
        #expect(board.maxX == EvidenceGraphPlacement.originReserve + EvidenceGraphPlacement.contentSize.width)
    }

    @Test func cardNearTheTopEdgePullsTheOriginUp() {
        let snapshot = snapshot(subjects: [placedSubject(id: "edge", x: downtown(50), y: downtown(1))], bridges: [])
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(board.origin.y == EvidenceGraphPlacement.originReserve - EvidenceGraphPlacement.growthStep)
        #expect(board.origin.x == EvidenceGraphPlacement.originReserve)
        #expect(board.size.height == EvidenceGraphPlacement.contentSize.height + EvidenceGraphPlacement.growthStep)
        #expect(board.maxY == EvidenceGraphPlacement.originReserve + EvidenceGraphPlacement.contentSize.height)
    }

    @Test func dragTowardTheLeftEdgeGrowsBeforeTheDrop() {
        let snapshot = snapshot(subjects: [placedSubject(id: "p1", x: downtown(12), y: downtown(50))], bridges: [])
        let atRest = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(atRest.origin.x == EvidenceGraphPlacement.originReserve)
        let dragged = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(
                in: snapshot,
                dragOffsets: ["p1": CGSize(width: -200, height: 0)]
            )
        )
        #expect(dragged.origin.x == EvidenceGraphPlacement.originReserve - EvidenceGraphPlacement.growthStep)
        #expect(dragged.size.width == EvidenceGraphPlacement.contentSize.width + EvidenceGraphPlacement.growthStep)
    }

    @Test func originStopsAtZero() {
        let snapshot = snapshot(subjects: [placedSubject(id: "far", x: downtown(-100), y: downtown(50))], bridges: [])
        let board = EvidenceGraphPlacement.canvas(
            fitting: EvidenceGraphPlacement.cardFrames(in: snapshot)
        )
        #expect(board.origin.x == 0)
        #expect(board.origin.y == EvidenceGraphPlacement.originReserve)
        #expect(board.maxX == EvidenceGraphPlacement.originReserve + EvidenceGraphPlacement.contentSize.width)
    }

    @Test func extremePositionsDoNotTrap() {
        let limit = EvidenceGraphPlacement.cellLimit
        let snapshot = snapshot(
            subjects: [placedSubject(id: "p1", x: Int64.max, y: Int64.min)],
            bridges: [placedBridge(id: "b1", x: Int64.min, y: Int64.max)]
        )
        let canvas = EvidenceGraphPlacement.canvas(fitting: EvidenceGraphPlacement.cardFrames(in: snapshot))
        let maxCell = EvidenceGraphPlacement.maxCell(on: canvas)
        #expect(abs(maxCell.gridX) <= limit)
        #expect(abs(maxCell.gridY) <= limit)
        #expect(EvidenceGraphPlacement.clampedCell(Int64.max) == limit)
        #expect(EvidenceGraphPlacement.clampedCell(Int64.min) == -limit)
        #expect(EvidenceGraphPlacement.clampedCell(7) == 7)
    }

    /// Hand-written cells are the pre-reserve layout. Composer results are already absolute.
    private func downtown(_ cell: Int64) -> Int64 {
        cell + EvidenceGraphPlacement.originReserveCells
    }

    private func snapshot(
        subjects: [EvidenceGraphPlacedSubject],
        bridges: [EvidenceGraphPlacedBridge]
    ) -> EvidenceGraphSnapshot {
        EvidenceGraphSnapshot(graphId: "src", subjects: subjects, bridges: bridges)
    }

    private func placedSubject(id: String, x: Int64, y: Int64) -> EvidenceGraphPlacedSubject {
        EvidenceGraphPlacedSubject(
            subject: CatalogSubject(
                id: id, ref: "CPR-1", sourceID: "src", subjectTypeID: "type-person",
                label: id, description: ""
            ),
            kind: .person,
            typeLabel: "Person",
            gridX: x,
            gridY: y,
            isCited: false
        )
    }

    private func placedBridge(id: String, x: Int64, y: Int64) -> EvidenceGraphPlacedBridge {
        EvidenceGraphPlacedBridge(
            subject: CatalogSubject(
                id: id, ref: "PTN-1", sourceID: "src", subjectTypeID: "type-participation",
                label: id, description: ""
            ),
            kind: .participation,
            typeLabel: "Participation",
            gridX: x,
            gridY: y,
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.participation.rawValue, in: CatalogConnectRule.productMatrix)
        )
    }
}
