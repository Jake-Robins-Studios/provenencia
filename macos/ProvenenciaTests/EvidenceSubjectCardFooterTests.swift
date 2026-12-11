import CoreGraphics
import Foundation
import Testing
@testable import Provenencia

/// S9-D8 footer: one fixed 44pt slot on primary cards — Promote until the
/// subject has an accepted Identity Claim, then the membership row.
@Suite
@MainActor
struct EvidenceSubjectCardFooterTests {
    @Test(arguments: [true, false])
    func promotingNeverChangesCardHeight(cited: Bool) {
        let before = restingHitMap(placedSubject(rows: cited ? 1 : 0, promoted: false)).size.height
        let after = restingHitMap(placedSubject(rows: cited ? 1 : 0, promoted: true)).size.height
        #expect(before == after)
    }

    @Test func citedFooterAddsHairlineAndSlot() {
        let layout = EvidenceSubjectCardLayout(
            placed: placedSubject(rows: 1, promoted: false), connectingFrom: false, orders: NameFormatOrders()
        )
        #expect(layout.footer.origin.y == layout.add!.origin.y + layout.add!.part.height + EvidenceCardRowLayout.hairline)
        #expect(layout.size.height == layout.footer.origin.y + EvidenceCardFooterLayout.height)
    }

    @Test(arguments: [true, false])
    func footerTargetIsFullWidthAtTheBottom(cited: Bool) {
        let card = placedSubject(rows: cited ? 1 : 0, promoted: false)
        let layout = restingHitMap(card)
        let frame = EvidenceSubjectCard.edgeFrame(for: card, layout: layout)
        let targets = EvidenceSubjectCard.actionTargets(for: card, availability: .ready, layout: layout)
        let promote = targets.first { $0.id == EvidenceSubjectCard.promoteActionID }
        #expect(EvidenceCardFooterLayout.height == 36)
        #expect(promote?.frame == CGRect(
            x: frame.minX, y: frame.maxY - 36, width: EvidenceSubjectCard.width, height: 36
        ))
        #expect(!targets.contains { $0.id == EvidenceSubjectCard.openHandleActionID })
        // Add property stays clear of the footer.
        let add = targets.first { $0.id == EvidenceSubjectCard.addPropertyActionID }
        #expect(add != nil)
        #expect(add.map { !$0.frame.intersects(promote?.frame ?? .zero) } == true)
    }

    @Test func promotedFooterSplitsHandleAndUnpromote() throws {
        let card = placedSubject(rows: 1, promoted: true)
        let layout = restingHitMap(card)
        let frame = EvidenceSubjectCard.edgeFrame(for: card, layout: layout)
        let targets = EvidenceSubjectCard.actionTargets(for: card, availability: .ready, layout: layout)
        let handle = try #require(targets.first { $0.id == EvidenceSubjectCard.openHandleActionID })
        let unpromote = try #require(targets.first { $0.id == EvidenceSubjectCard.unpromoteActionID })
        #expect(!handle.frame.intersects(unpromote.frame))
        #expect(handle.frame.height == 36 && unpromote.frame.height == 36)
        #expect(handle.frame.maxY == frame.maxY && unpromote.frame.maxY == frame.maxY)
        #expect(unpromote.frame.width == 36)
        #expect(unpromote.frame.maxX == frame.maxX)
        #expect(handle.frame.width + 1 + unpromote.frame.width == EvidenceSubjectCard.width)
        #expect(unpromote.help == "Unpromote")
        #expect(handle.help == nil)

        for other in [placedSubject(rows: 1, promoted: false), placedSubject(rows: 0, promoted: false)] {
            let ids = EvidenceSubjectCard.actionTargets(for: other, availability: .ready, layout: restingHitMap(other)).map(\.id)
            #expect(!ids.contains(EvidenceSubjectCard.unpromoteActionID))
        }

        // A filed bridge card has no Unpromote square either.
        let bridge = EvidenceGraphPlacedBridge(
            subject: CatalogSubject(id: "b1", ref: "REL-3RN7K", sourceID: "x", subjectTypeID: "t", label: "", description: ""),
            kind: .relationship,
            typeLabel: "Relationship",
            gridX: 5,
            gridY: 5,
            isCited: true,
            observations: [
                CatalogObservation(
                    id: "o1", ref: "OBS-1", citationID: "c", subjectID: "b1", propertyID: "p1",
                    polarity: "positive", valueText: "Value 1", valueInteger: nil, valueDateID: "", valueNameID: "",
                    valueSubjectID: "", valueTermID: "", propertyKey: "k1", propertyLabel: "Prop 1", propertyValueType: "text"
                ),
            ],
            membership: CatalogSubjectMembership(
                subjectID: "b1", claimID: "cb1",
                entity: CatalogCanonicalEntity(id: "eb1", ref: "REL-7KD45", subjectTypeID: "t", label: ""),
                kind: "relationship"
            ),
            rule: CatalogConnectRule.bridge(EvidenceBridgeKind.relationship.rawValue, in: CatalogConnectRule.productMatrix)
        )
        let snapshot = EvidenceGraphSnapshot(graphId: "x", bridges: [bridge])
        let bridgeIDs = EvidenceBridgeCard.actionTargets(
            for: bridge, availability: .ready, layout: restingHitMap(bridge, in: snapshot)
        ).map(\.id)
        #expect(!bridgeIDs.contains(EvidenceSubjectCard.unpromoteActionID))
    }

    @Test func membershipSwapsPromoteForOpenHandle() {
        let card = placedSubject(rows: 1, promoted: true)
        let ids = EvidenceSubjectCard.actionTargets(for: card, availability: .ready, layout: restingHitMap(card)).map(\.id)
        #expect(ids.contains(EvidenceSubjectCard.openHandleActionID))
        #expect(!ids.contains(EvidenceSubjectCard.promoteActionID))
    }

    @Test func promoteNeedsNoArtifact() {
        let card = placedSubject(rows: 0, promoted: false)
        let ids = EvidenceSubjectCard.actionTargets(for: card, availability: .unavailable, layout: restingHitMap(card)).map(\.id)
        #expect(ids.contains(EvidenceSubjectCard.promoteActionID))
        #expect(!ids.contains(EvidenceSubjectCard.addPropertyActionID))
    }

    @Test func footerAccessibilityNames() {
        #expect(EvidenceSubjectCard.footerAccessibilityActionName(for: placedSubject(rows: 1, promoted: false))
            == L10n.EvidenceGraph.promoteAccessibility(label: "James Robins", ref: "CPR-2AB91"))
        #expect(EvidenceSubjectCard.footerAccessibilityActionName(for: placedSubject(rows: 1, promoted: true))
            == L10n.EvidenceGraph.openHandleAccessibility(kind: .person, ref: "PER-7KD45"))
    }

    @Test func membershipTitleReadsTheSummary() {
        func titled(_ summary: CatalogConclusionSummary?, kind: String = "place") -> CatalogSubjectMembership {
            CatalogSubjectMembership(
                subjectID: "s1", claimID: "c1",
                entity: CatalogCanonicalEntity(id: "e1", ref: "PLC-1", subjectTypeID: "t", label: "the old mill"),
                kind: kind, summary: summary
            )
        }
        func place(_ names: [String], _ source: CatalogTitleSource) -> CatalogConclusionSummary {
            .place(CatalogPlaceSummary(
                entity: CatalogCanonicalEntity(id: "e1", ref: "PLC-1", subjectTypeID: "t", label: "the old mill"),
                names: names, titleSource: source
            ))
        }
        #expect(ConclusionSummaryDisplay.namedTitle(membership: titled(place(["Leeds"], .name))) == .name("Leeds"))
        let labelled = CatalogConclusionSummary.person(CatalogPersonSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PER-1", subjectTypeID: "t", label: "Mother of James"),
            name: nil, nameValueCount: 0, titleSource: .label
        ))
        #expect(ConclusionSummaryDisplay.namedTitle(membership: titled(labelled, kind: "person")) == .label("Mother of James"))
        #expect(ConclusionSummaryDisplay.namedTitle(membership: titled(place([], .ref))) == nil)
        #expect(ConclusionSummaryDisplay.namedTitle(membership: titled(nil)) == nil)
    }
}
