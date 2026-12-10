import AppKit
import SwiftUI
import Testing
@testable import Provenencia

/// Hit targets and edge frames come from each card's painted layout, so they
/// stay on the paint when titles, descriptions, or values wrap.
@Suite
@MainActor
struct EvidenceCardLayoutTests {
    /// Renders `view` at scale 1 and returns its bitmap.
    private func bitmap(of view: EvidenceCardView) throws -> NSBitmapImageRep {
        NSBitmapImageRep(cgImage: try #require(view.renderImage(scale: 1)))
    }

    /// Builds the live card and returns the layout it measured plus the height
    /// actually drawn: card-body rows (alpha > 0.7; uncited cards paint at 0.76, shadows stay
    /// under ~0.1 but darken the card's anti-aliased bottom row) down the centre column. (Not
    /// `fittingSize` — AppKit's ideal size over-reports wrapped text by ~4pt.)
    private func measure(_ card: EvidenceCanvasCard) throws -> (EvidenceCardLayout, CGFloat) {
        let view = EvidenceCardView(card: card, actions: [])
        let rep = try bitmap(of: view)
        let x = rep.pixelsWide / 2
        var top = -1
        var bottom = -1
        for y in 0..<rep.pixelsHigh where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.7 {
            if top < 0 { top = y }
            bottom = y
        }
        let scale = CGFloat(rep.pixelsHigh) / view.bounds.height
        return (view.layout, CGFloat(bottom - top + 1) / scale)
    }

    private func measureSubject(_ p: EvidenceGraphPlacedSubject) throws -> (EvidenceCardLayout, CGFloat) {
        try measure(EvidenceCanvasCard(placed: .subject(p), text: EvidenceCardText(subject: p), state: .resting))
    }

    nonisolated static let cases: [String] = ["uncited", "uncited+description", "cited1", "cited3", "cited3+promoted", "longHandleName+promoted",
                                  "longTitle", "wrappedValues", "longDescription"]

    private func fixture(_ name: String) -> EvidenceGraphPlacedSubject {
        switch name {
        case "uncited": placedSubject(rows: 0)
        case "uncited+description": placedSubject(rows: 0, description: "Son, age 14, line 13")
        case "cited1": placedSubject(rows: 1)
        case "cited3": placedSubject(rows: 3)
        case "cited3+promoted": placedSubject(rows: 3, promoted: true)
        case "longHandleName+promoted":
            placedSubject(rows: 1, promoted: true, handleName: "James Alexander Robins of Wellington North Township")
        case "longTitle": placedSubject(rows: 1, label: "James Alexander Robins of Wellington North Township")
        case "wrappedValues": placedSubject(rows: 2, value: "Agricultural labourer and part-time blacksmith of the township")
        default: placedSubject(rows: 1, description: "Son, age 14, line 13, listed under his father with a note in the margin about schooling")
        }
    }

    @Test(arguments: cases)
    func measuredLayoutMatchesThePaint(name: String) throws {
        let card = fixture(name)
        let (layout, drawn) = try measureSubject(card)
        #expect(abs(layout.size.height - drawn) < 0.5)
        #expect(EvidenceSubjectCard.edgeFrame(for: card, layout: layout).height == layout.size.height)

        // Footer: 36pt, flush with the painted bottom, and its hit band is exactly that.
        let footerID = card.membership == nil ? EvidenceSubjectCard.promoteActionID : EvidenceSubjectCard.openHandleActionID
        // A long promoted name wraps to two lines and grows the footer; every other footer is 36pt.
        let footerHeight = try #require(layout.regions[footerID]).height
        #expect(name == "longHandleName+promoted" ? footerHeight > 36 : abs(footerHeight - 36) < 0.5)
        if card.membership != nil {
            // The handle row and the Unpromote square are the footer's two painted pieces.
            let slot = try #require(layout.regions[EvidenceSubjectCard.unpromoteActionID])
            #expect(abs(slot.width - 36) < 0.5 && abs(slot.height - footerHeight) < 0.5)
            #expect(abs(slot.maxX - layout.size.width) < 0.5)
            #expect(abs(slot.maxY - layout.size.height) < 0.5)
            let handle = try #require(layout.regions[EvidenceSubjectCard.openHandleActionID])
            let footer = EvidenceCardFooterLayout(promoted: true, width: layout.size.width, paddingX: EvidenceSubjectCardLayout.paddingX, name: EvidenceCardFooterLayout.promotedName(for: card, orders: NameFormatOrders())?.text ?? "")
            guard case .promoted(let part, _, _, _, _, _) = footer.content else {
                Issue.record("a promoted footer holds a handle")
                return
            }
            #expect(abs(handle.minX - part.minX) < 0.5 && abs(handle.width - part.width) < 0.5)
            #expect(handle.maxX <= slot.minX)
        }
        let footer = try #require(layout.regions[footerID])
        #expect(abs(footer.height - footerHeight) < 0.5)
        #expect(abs(footer.maxY - layout.size.height) < 0.5)

        let frame = EvidenceSubjectCard.edgeFrame(for: card, layout: layout)
        let targets = EvidenceSubjectCard.actionTargets(for: card, availability: .ready, layout: layout)
        let footerHit = try #require(targets.first { $0.id == footerID })
        #expect(abs(footerHit.frame.maxY - frame.maxY) < 0.5)
        #expect(abs(footerHit.frame.height - footerHeight) < 0.5)
        if card.membership != nil {
            #expect(targets.contains { $0.id == EvidenceSubjectCard.unpromoteActionID })
        }

        // Every property row has a hit band on its painted row; bands never overlap.
        for observation in card.observations {
            let id = EvidenceSubjectCard.editPropertyActionID(observationID: observation.id)
            let painted = try #require(layout.regions[id])
            let hit = try #require(targets.first { $0.id == id })
            #expect(abs(hit.frame.minY - (frame.minY + painted.minY)) < 0.5)
            #expect(abs(hit.frame.height - painted.height) < 0.5)
        }
        let bands = targets.filter { $0.id != EvidenceSubjectCard.editActionID && $0.id != EvidenceSubjectCard.deleteActionID }
        for (i, a) in bands.enumerated() {
            for b in bands.dropFirst(i + 1) {
                #expect(!a.frame.intersects(b.frame), "\(a.id) overlaps \(b.id)")
            }
        }
    }

    /// One click on a card's body selects it and runs no action: only an icon, a row or a footer
    /// does, and the edit sheet comes from the pencil, Return or a double click's first press (USR-3).
    @Test(arguments: ["uncited", "cited3", "cited3+promoted"])
    func aClickOnTheBodySelectsAndRunsNoAction(name: String) throws {
        let card = fixture(name)
        let layout = EvidenceCardView(
            card: EvidenceCanvasCard(placed: .subject(card), text: EvidenceCardText(subject: card), state: .resting),
            actions: []
        ).layout
        let origin = EvidenceSubjectCard.origin(for: card)
        let target = GraphCanvasHitTarget(
            id: card.id, frame: EvidenceSubjectCard.edgeFrame(for: card, layout: layout), acceptsConnect: true,
            actions: EvidenceSubjectCard.actionTargets(for: card, availability: .ready, layout: layout)
        )
        let pointer = GraphCanvasPointerController()
        pointer.hitTargets = [target]
        var selected: String?
        var actions: [String] = []
        pointer.onSelect = { selected = $0 }
        pointer.onItemAction = { actions.append($1) }
        // The title's left end: on the card, clear of the icons at the right.
        let point = CGPoint(x: origin.x + 30, y: origin.y + 14)
        pointer.mouseDown(gridPoint: point, windowPoint: .zero)
        pointer.mouseUp(gridPoint: point, windowPoint: .zero)
        #expect(selected == card.id)
        #expect(actions.isEmpty)
    }

    @Test func bridgeTargetsFollowThePaint() throws {
        let bridge = placedBridge()
        let snapshot = EvidenceGraphSnapshot(graphId: "x", bridges: [bridge])
        let (layout, drawn) = try measure(
            EvidenceCanvasCard(placed: .bridge(bridge), text: EvidenceCardText(bridge: bridge, in: snapshot), state: .resting)
        )
        #expect(abs(layout.size.height - drawn) < 0.5)
        let frame = EvidenceBridgeCard.contentFrame(for: bridge, layout: layout)
        #expect(frame.height == layout.size.height)
        let targets = EvidenceBridgeCard.actionTargets(for: bridge, availability: .ready, layout: layout)
        let add = try #require(targets.first { $0.id == EvidenceSubjectCard.addPropertyActionID })
        let addPaint = try #require(layout.regions[EvidenceSubjectCard.addPropertyActionID])
        #expect(abs(add.frame.minY - (frame.minY + addPaint.minY)) < 0.5)
        #expect(abs(add.frame.maxY - frame.maxY) < 0.5)
    }

    /// A cited card with one row of the given polarity.
    private func placed(polarity: ObservationPolarity, value: String) -> EvidenceGraphPlacedSubject {
        var row = observation(0)
        row.polarity = polarity.rawValue
        row.valueText = value
        var p = placedSubject(rows: 1)
        p.observations = [row]
        return p
    }

    /// The tag narrows the value, so a value that just fits a positive row
    /// wraps, and the row grows, on a negative one.
    @Test func negatedRowHeightCountsTheTag() throws {
        func rowHeight(_ polarity: ObservationPolarity, _ value: String) throws -> CGFloat {
            let (layout, _) = try measureSubject(placed(polarity: polarity, value: value))
            return try #require(layout.regions[EvidenceSubjectCard.editPropertyActionID(observationID: "o0")]).height
        }
        // Single letters, so one step is narrower than the tag.
        let values = (10...50).map { Array(repeating: "n", count: $0).joined(separator: " ") }
        #expect(try values.contains { try rowHeight(.negative, $0) > rowHeight(.positive, $0) })
    }

    @Test func ghostCardMatchesTheLiveLayout() {
        let p = placedSubject(rows: 0)
        let ghost = EvidenceCardView(ghostOf: .ghost(p))
        let live = EvidenceCardView(
            card: EvidenceCanvasCard(placed: .subject(p), text: EvidenceCardText(subject: p), state: .resting),
            actions: []
        )
        #expect(ghost.layout == live.layout)
    }

    @Test func ghostCardIsNotAnAccessibilityElement() {
        let p = placedSubject(rows: 0)
        let ghost = EvidenceCardView(ghostOf: .ghost(p))
        #expect(!ghost.isAccessibilityElement())
        #expect((ghost.accessibilityLabel() ?? "").isEmpty)
        #expect(ghost.accessibilityIdentifier().isEmpty)
        #expect((ghost.accessibilityCustomActions() ?? []).isEmpty)

        let live = EvidenceCardView(
            card: EvidenceCanvasCard(placed: .subject(p), text: EvidenceCardText(subject: p), state: .resting),
            actions: []
        )
        #expect(live.isAccessibilityElement())
        #expect(live.accessibilityIdentifier() == "evidenceGraph.subject.s")
    }
}
