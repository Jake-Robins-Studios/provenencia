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

    /// The room under a row's value matches the room over its name line, for one line and for two.
    @Test func aRowIsPaddedTheSameAboveAndBelow() throws {
        let font = EvidenceCardFonts.value
        let line = font.ascender - font.descender + font.leading
        let short = row(observation(0))
        let wrapped = row(observation(0, value: "Agricultural labourer and part-time blacksmith of the township"))
        for (layout, lines) in [(short, CGFloat(1)), (wrapped, CGFloat(2))] {
            let below = layout.height - EvidenceCardRowLayout.valueY - lines * line
            #expect(abs(below - EvidenceCardRowLayout.labelY) < 1)
        }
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
        #expect(slot.rect.minX == tag.rect.maxX + 6)

        var likeness = observation(0, value: "")
        likeness.valueText = ""
        likeness.depiction = CatalogDepictionValue(regionJSON: "{}", imageRelPath: "objects/aa/bb/face.png")
        #expect(row(likeness).height >= 60)
    }

    @Test func aNegativeRowHasAPillBeforeAPlainValue() throws {
        var negated = observation(0, value: "Miner")
        negated.polarity = ObservationPolarity.negative.rawValue
        let layout = row(negated)
        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: 13)
        let tag = try #require(layout.negatedTag)
        #expect(tag.rect.minX == leading)
        #expect(tag.rect.minY == 26)
        #expect(tag.rect.height == 15)
        let word = PVTextMetrics.textWidth(tag.text, font: EvidenceCardFonts.negatedTag, kern: 0.72)
        #expect(tag.rect.width == word + 10)
        guard case .text(let slot) = layout.value else {
            Issue.record("a text row holds a text value")
            return
        }
        #expect(slot.rect.minX == tag.rect.maxX + 6)

        let positive = row(observation(0, value: "Miner"))
        #expect(positive.negatedTag == nil)
        guard case .text(let plain) = positive.value else {
            Issue.record("a text row holds a text value")
            return
        }
        #expect(plain.rect.minX == leading)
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
        // A connection's header has the delete icon alone.
        #expect(bridge.editHit == nil && bridge.editIcon == nil)
        #expect(subject.editHit?.midX == subject.editIcon?.midX)
        for header in [subject, bridge] {
            #expect(header.deleteHit.midX == header.deleteIcon.midX)
            for hit in [header.editHit, header.deleteHit].compactMap({ $0 }) {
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
        // As high as a one-line row, so opening one moves nothing.
        #expect(property.rect.height == EvidenceCardRowLayout.oneLineHeight)
        #expect(value.rect.height == EvidenceCardRowLayout.oneLineHeight)
        // The value step's field, underline included, clears the rule under the row.
        #expect(value.field.maxY < value.rect.maxY - EvidenceCardOpenRowLayout.ruleWidth)
        #expect(property.rules.count == 2)
        #expect(property.rules.allSatisfy { $0.height == 2 })
        #expect(property.field.midY == property.rect.midY)
        #expect(value.field.maxX <= value.rect.maxX - 13)
        #expect(value.title.maxY <= value.field.minY + 2)
        #expect(property.field.size == value.field.size)
    }

    @Test func anOpenPictureRowHasATile() throws {
        let plain = EvidenceCardOpenRowLayout(step: .value, width: 264, paddingX: 13)
        let picture = EvidenceCardOpenRowLayout(step: .value, editsPicture: true, width: 264, paddingX: 13)
        let tile = try #require(picture.tile)
        #expect(plain.tile == nil)
        #expect(picture.rect.insetBy(dx: 0, dy: 0).contains(tile))
        #expect(tile.width == tile.height && tile.width < EvidenceCardRowLayout.likenessTile)
        #expect(tile.minY >= picture.title.maxY - 2 && tile.maxY <= picture.rect.maxY - EvidenceCardOpenRowLayout.ruleWidth)
        // The open row is as high as the saved picture's row it takes the place of.
        let saved = EvidenceCardRowLayout(
            observation: entryObservation(
                id: "o", citationID: "c", subjectID: "s", property: entryLikeness, valueDepictionID: "d",
                depiction: CatalogDepictionValue(regionJSON: "{}", imageRelPath: "objects/a.png")
            ),
            width: 264, paddingX: 13, orders: NameFormatOrders()
        )
        #expect(picture.height == saved.height)
        // The property step has no tile.
        #expect(EvidenceCardOpenRowLayout(step: .property, editsPicture: true, width: 264, paddingX: 13).tile == nil)

        // The open row's saved picture is loaded with the card's rows.
        let open = EvidenceCardOpenRow(
            step: .value, propertyLabel: "Likeness", error: nil, isSaving: false, observationID: "o", inSheet: true,
            savedValue: .likeness(relPath: "objects/a.png")
        )
        #expect(open.editsPicture)
        #expect(EvidenceCardView.likenessRelPaths(rows: [], open: open) == ["objects/a.png"])
        var text = open
        text.savedValue = .text("1838")
        #expect(!text.editsPicture)
        #expect(EvidenceCardView.likenessRelPaths(rows: [], open: text).isEmpty)
    }

    @Test func negativeSitsOnTheNameLine() throws {
        let leading = EvidenceCitedPropertyMarks.leadingInset(shell: 13)
        let offered = EvidenceCardOpenRowLayout(step: .value, offersNegative: true, width: 264, paddingX: 13)
        let negative = try #require(offered.negative)
        #expect(negative.minY == 7 && negative.maxY == 25)
        #expect(negative.maxX == 264 - EvidenceCardOpenRowLayout.negativeTrailing + 3)
        #expect(offered.title.minX == leading)
        #expect(offered.title.maxX == negative.minX - 8)
        #expect(offered.errorIcon.minY == 26)
        #expect(offered.errorIcon.minY > negative.maxY)
        #expect(offered.title.width >= 100)
        #expect(offered.rect.height == EvidenceCardOpenRowLayout.height)

        let plain = EvidenceCardOpenRowLayout(step: .value, width: 264, paddingX: 13)
        #expect(plain.negative == nil)
        #expect(plain.title.width == plain.field.width)
        let property = EvidenceCardOpenRowLayout(step: .property, width: 264, paddingX: 13)
        #expect(property.negative == nil)
        #expect(property.rect.height == EvidenceCardOpenRowLayout.height)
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

    /// A promoted name is one line cut to fit, so the footer is the 36 pt an unpromoted card has,
    /// whatever the name (user, 2026-12-10): the name's box is one line high and inside the handle.
    @Test func aPromotedNameIsOneLineAndTheFooterStaysOneLineTall() {
        let unpromoted = EvidenceCardFooterLayout(promoted: false, width: 264, paddingX: 13)
        let footer = EvidenceCardFooterLayout(promoted: true, width: 264, paddingX: 13)
        guard case .promoted(let handle, _, _, _, let name, _) = footer.content else {
            Issue.record("a promoted footer holds a name")
            return
        }
        #expect(footer.height == unpromoted.height && footer.height == 36)
        #expect(name.height == 16 && name.midY == 18)
        #expect(name.maxX < handle.maxX)
    }
}
