import AppKit
import Testing
@testable import Provenencia

/// A card's parts are layouts of their content and width alone.
@Suite
@MainActor
struct EvidenceCardPartLayoutTests {
    private func row(_ observation: CatalogObservation) -> EvidenceCardRowLayout {
        EvidenceCardRowLayout(observation: observation, width: 264, paddingX: 13, orders: NameFormatOrders())
    }

    @Test func rowHeightFollowsItsValue() throws {
        let short = row(observation(0))
        let wrapped = row(observation(0, value: "Agricultural labourer and part-time blacksmith of the township"))
        #expect(wrapped.height > short.height)
        for layout in [short, wrapped] {
            guard case .text(let slot) = layout.value else {
                Issue.record("a text row holds a text value")
                return
            }
            #expect(slot.rect.maxY <= layout.height)
            #expect(layout.negatedTag == nil)
        }

        var negated = observation(0)
        negated.polarity = ObservationPolarity.negative.rawValue
        let tagged = row(negated)
        let tag = try #require(tagged.negatedTag)
        guard case .text(let slot) = tagged.value, case .text(let plain) = short.value else {
            Issue.record("a text row holds a text value")
            return
        }
        #expect(tagged.isNegated)
        #expect(slot.rect.minX > plain.rect.minX)
        #expect(slot.rect.minX == tag.rect.maxX + PVSpacing.space2)

        var likeness = observation(0, value: "")
        likeness.valueText = ""
        likeness.depiction = CatalogDepictionValue(regionJSON: "{}", imageRelPath: "objects/aa/bb/face.png")
        #expect(row(likeness).height >= 60)
    }

    /// A saved row is spoken the way its card speaks it: negation and the key as a missing label.
    @Test func aRowIsSpokenOneWay() throws {
        var negated = observation(0)
        negated.polarity = ObservationPolarity.negative.rawValue
        negated.propertyLabel = ""
        let spoken = EvidenceCardRowLayout.spoken(for: negated, orders: NameFormatOrders())
        #expect(spoken == row(negated).spoken)
        #expect(spoken.hasPrefix(negated.propertyKey + ", " + L10n.string(L10n.EvidenceGraph.negatedAccessibility)))
    }

    @Test func growingARowMovesItsPartsTogether() throws {
        let short = row(observation(0))
        let grown = short.grown(by: 20)
        #expect(grown.height == short.height + 20)
        #expect(grown.rect.height == grown.height)
        guard case .text(let slot) = grown.value else {
            Issue.record("a text row holds a text value")
            return
        }
        #expect(slot.rect.height == grown.height - EvidenceCardRowLayout.valueY - 9)
    }

    @Test func headerHoldsTheTitleItPaints() throws {
        // Wraps in the bridge's painted title slot (142pt) but not at the full block width (194pt).
        let header = EvidenceCardHeaderLayout(
            title: "Baptism witness, St Mary's", typeLine: "Participation", style: .bridgeCited,
            width: 232, paddingX: 11, minHeight: 22
        )
        let title = try #require(header.title)
        let oneLine = PVTextMetrics.fontLineHeight(EvidenceCardFonts.title(size: 14))
        #expect(title.rect.height > oneLine)
        let typeLineEnd = header.typeLine.rect.minY + PVTextMetrics.fontLineHeight(EvidenceCardFonts.typeLine(size: 9.5))
        #expect(header.height >= typeLineEnd)
    }

    @Test func headerHitsCentreOnIcons() {
        let subject = EvidenceCardHeaderLayout(
            title: "James Robins", typeLine: "Person", style: .subject, width: 264, paddingX: 13, minHeight: 28
        )
        let bridge = EvidenceCardHeaderLayout(
            title: nil, typeLine: "Participation", style: .bridgeCited, width: 232, paddingX: 11, minHeight: 22
        )
        for header in [subject, bridge] {
            #expect(header.editHit.midX == header.editIcon.midX)
            #expect(header.deleteHit.midX == header.deleteIcon.midX)
            for hit in [header.editHit, header.deleteHit] {
                #expect(hit.width == 28 && hit.height == 28)
                #expect(hit.minY == 0)
            }
        }
        let subjectTrailing: CGFloat = 264 - 13
        let bridgeTrailing: CGFloat = 232 - 11
        #expect(subject.deleteIcon.maxX == subjectTrailing)
        #expect(bridge.deleteIcon.maxX == bridgeTrailing)
    }

    @Test func footerPartsSplitHandleAndSlot() throws {
        let promoted = EvidenceCardFooterLayout(promoted: true, width: 264, paddingX: 13)
        guard case .promoted(let handle, let hairline, let slot, let ref, let name, let chevron) = promoted.content else {
            Issue.record("a promoted footer holds a handle and a slot")
            return
        }
        #expect(slot == CGRect(x: 264 - 36, y: 0, width: 36, height: 36))
        #expect(hairline.maxX == slot.minX)
        #expect(handle.maxX == hairline.minX)
        #expect(ref.minX == 13 && ref.midY == 18)
        #expect(name.minX > ref.maxX && name.maxX <= chevron.minX)
        #expect(chevron.maxX < handle.maxX)
        #expect(promoted.height == 36)

        let promote = EvidenceCardFooterLayout(promoted: false, width: 264, paddingX: 13)
        guard case .promote(let icon, let label) = promote.content else {
            Issue.record("an unpromoted footer holds Promote")
            return
        }
        #expect(icon.minX == 13)
        #expect(label.minX > icon.maxX)
        #expect(promote.height == 36)
    }

    @Test func openRowIsOneHeightInEveryStep() {
        let property = EvidenceCardOpenRowLayout(step: .property, width: 264, paddingX: 13)
        let value = EvidenceCardOpenRowLayout(step: .value, width: 264, paddingX: 13)
        #expect(property.rect.height == 56 && value.rect.height == 56)
        #expect(property.rules.count == 2)
        #expect(property.rules.allSatisfy { $0.height == 2 })
        #expect(property.field.midY == property.rect.midY)
        #expect(value.field.maxX <= value.rect.maxX - 13)
        #expect(value.title.maxY <= value.field.minY + 2)
        #expect(property.field.size == value.field.size)
    }

    @Test func competingRowsCarryTheirNoteAndSayItAloud() throws {
        let first = observation(0)
        var second = observation(1)
        second.propertyKey = first.propertyKey
        let other = observation(2)
        let rows = EvidenceCardRowLayout.layouts(
            for: [first, second, other],
            cardinalityByKey: [first.propertyKey: .single],
            width: 264, paddingX: 13, orders: NameFormatOrders()
        )
        let note = L10n.EvidenceGraph.conflictOneOf(count: 2)
        #expect(rows[0].conflictNote?.text == note && rows[1].conflictNote?.text == note)
        #expect(rows[0].spoken.hasSuffix(note))
        #expect(rows[2].conflictNote == nil)
        #expect(!rows[2].spoken.contains(note))
    }

    @Test func aLongPromotedNameWrapsToTwoLinesThenGrowsTheFooter() {
        let one = EvidenceCardFooterLayout(promoted: true, width: 264, paddingX: 13, name: "Hale")
        let long = EvidenceCardFooterLayout(
            promoted: true, width: 264, paddingX: 13,
            name: "Reverend Jonathan Hale of the Parish of St Mary at Hill and All Saints"
        )
        #expect(one.height == 36)
        #expect(long.height > one.height)
    }

    /// A name the paint draws on one line keeps the 36 pt footer an unpromoted card has (USR-4).
    @Test func aPromotedNameThatFitsOneLineKeepsTheFooterOneLineTall() {
        let unpromoted = EvidenceCardFooterLayout(promoted: false, width: 264, paddingX: 13)
        for name in ["Mr. Franklin Douglas", "Franklin Douglas", "Hale"] {
            let footer = EvidenceCardFooterLayout(promoted: true, width: 264, paddingX: 13, name: name)
            let font = EvidenceCardFonts.footerName(italic: false)
            guard case .promoted(_, _, _, _, let nameRect, _) = footer.content else {
                Issue.record("a promoted footer holds a name")
                return
            }
            let width = nameRect.width
            let drawn = PVTextMetrics.textHeight(name, width: width, font: font, maxLines: EvidenceCardFooterLayout.nameLines)
            let lines = Int((drawn / ceil(PVTextMetrics.fontLineHeight(font))).rounded())
            #expect(lines == 1, "\(name) draws \(lines) lines")
            #expect(footer.height == unpromoted.height, "\(name) footer \(footer.height)")
        }
    }
}
