import Foundation
import Testing
@testable import Provenencia

struct PlaceDetailTests {
    private typealias D = ReconciledValueDisplayTests
    private let en = Locale(identifier: "en_US")

    private func detail(
        label: String = "",
        ref: String = "PLC-2MT40",
        fields: [CatalogConclusionField] = [],
        members: Int = 1,
        placeSummary: CatalogPlaceSummary? = nil
    ) -> CatalogConclusionDetail {
        CatalogConclusionDetail(
            entity: CatalogCanonicalEntity(id: "e1", ref: ref, subjectTypeID: "t", label: label),
            fields: fields,
            memberCount: members,
            summary: placeSummary.map { .place($0) }
        )
    }

    private func content(_ detail: CatalogConclusionDetail) -> PlaceDetailContent {
        PlaceDetailContent(detail: detail, locale: en)
    }

    private func rel(
        id: String,
        title: String,
        kind: String,
        start: Int? = nil,
        end: Int? = nil,
        dating: CatalogDating? = nil
    ) -> CatalogPlaceRelationship {
        CatalogPlaceRelationship(
            entity: CatalogCanonicalEntity(id: id, ref: "PLC-\(id)", subjectTypeID: "t", label: ""),
            title: title,
            kind: kind,
            dating: dating ?? (start == nil && end == nil
                ? CatalogDating()
                : CatalogDating(kind: .span, low: start.map(year), high: end.map(year), openLow: start == nil, openHigh: end == nil))
        )
    }

    private func year(_ year: Int) -> CatalogDateValueInput {
        CatalogDateValueInput(kind: "point", startYear: Int32(year))
    }

    private func dateField(_ key: String, _ date: CatalogDateValueInput, id: String) -> CatalogConclusionField {
        D.field(
            "single", key: key, label: key, valueType: "date",
            [D.value(1, "kept", .date(date))],
            outcomes: [D.outcome(id, "kept", title: "Gazetteer", recorded: .date(date))],
            counts: .init(records: 1, sources: 1)
        )
    }

    private func asOfField(_ dates: [CatalogDateValueInput]) -> CatalogConclusionField {
        D.field(
            "multiple", key: "as_of", label: "As of", valueType: "date",
            dates.enumerated().map { D.value($0.offset + 1, "kept", .date($0.element)) },
            outcomes: dates.enumerated().map {
                D.outcome("as_of-\($0.offset + 1)", "kept", rank: $0.offset + 1, title: "Gazetteer", recorded: .date($0.element))
            },
            counts: .init(records: dates.count, sources: dates.count)
        )
    }

    /// The Properties Go names behind a Place's dating, in the Period row's order.
    private let start = CatalogDatingProperty(key: "start_date", role: .start)
    private let asOf = CatalogDatingProperty(key: "as_of", role: .asOf)
    private let end = CatalogDatingProperty(key: "end_date", role: .end)

    private func period(
        _ fields: [CatalogConclusionField],
        dating: CatalogDating,
        properties: [CatalogDatingProperty]? = nil
    ) -> ReconciledValueRowModel {
        let summary = CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PLC-2MT40", subjectTypeID: "t", label: ""),
            names: ["Lilienthal"],
            dating: dating,
            datingProperties: properties ?? [start, asOf, end],
            titleSource: .name
        )
        return content(detail(label: "Lilienthal", fields: fields, placeSummary: summary)).rows[1]
    }

    /// Two kept toponyms are both listed, each with its Source count. A weak
    /// spelling stays in the sheet's records and is not a displayed name.
    @Test func keptNamesAreAllListedAndAWeakSpellingStaysInTheSheet() {
        let field = D.field(
            "multiple", key: "toponym", label: "Toponym", valueType: "text",
            [
                D.value(1, "kept", support: 3, .text("Toronto")),
                D.value(2, "kept", support: 1, .text("Tkaronto")),
                D.value(3, "weak", .text("Torento")),
            ],
            outcomes: [
                D.outcome("census", "kept", source: "s-census", recorded: .text("Toronto")),
                D.outcome("map", "kept", rank: 2, source: "s-map", recorded: .text("Tkaronto")),
                D.outcome("letter", "weak", rank: 3, source: "s-letter", title: "Letter, 1793",
                          recorded: .text("Torento"), credibilityOffset: -1),
            ],
            counts: .init(records: 3, sources: 2)
        )
        let toronto = CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PLC-2MT40", subjectTypeID: "t", label: "York"),
            names: ["Toronto"],
            titleSource: .name
        )
        let page = content(detail(label: "York", fields: [field], placeSummary: toronto))
        let names = page.rows[0]
        #expect(page.title == .name("Toronto"))
        #expect(names.label == "Names")
        #expect(names.shown.listedValues.map(\.text) == ["Toronto", "Tkaronto"])
        #expect(names.shown.listedValues.map(\.support) == ["3 Sources", "1 Source"])
        #expect(names.shown.badge == nil)
        #expect(names.otherValuesLabel == nil)
        #expect(names.accessibilityLabel == "Names, Toronto; Tkaronto, 2 values from 2 Sources")
        #expect(names.provenanceContent(records: D.readOf(field)).records.map(\.id).contains("letter"))
        #expect(!names.shown.listedValues.map(\.text).contains("Torento"))
        #expect(names.provenanceContent(records: D.readOf(field)).records.first { $0.id == "letter" }?.phrase.contains("weak") == true)
    }

    /// AC-1.4: a toponym with no records is the empty row, whatever outcomes it carries.
    @Test func namesRowIsEmptyWithNoRecords() {
        let field = D.field(
            "multiple", key: "toponym", label: "Toponym", valueType: "text", [D.value(1, "kept", .text("Toronto"))],
            counts: .init(records: 0, sources: 0)
        )
        let names = content(detail(label: "York", fields: [field])).rows[0]
        #expect(names.shown.lead == nil && names.shown.emptyText == "No names recorded" && !names.hasRecords)
    }

    @Test func periodAndRelationshipsAreStatedEmpty() {
        let page = content(detail(label: "York"))
        #expect(page.rows.map(\.label) == ["Names", "Period"])
        #expect(page.rows[0].shown.lead == nil)
        #expect(page.rows[0].shown.emptyText == "No names recorded")
        #expect(page.rows[1].shown.lead == nil)
        #expect(page.rows[1].shown.emptyText == "No period recorded")
        #expect(page.rows[1].recordCount == 0)
        #expect(page.chain == "No parent place recorded")
        #expect(!page.chainIsRecorded)
        #expect(page.sections.map { L10n.string($0.title) } == ["Part of", "Contains", "Succession"])
        #expect(page.sections.map(\.aside) == [
            "Span is when the link holds",
            "Direct children only",
            "Renames and mergers · not part of the hierarchy",
        ])
        #expect(page.sections.map(\.emptyText) == [
            "Not part of any recorded place",
            "No places recorded as part of this one",
            "No predecessor or successor recorded",
        ])
        #expect(page.sections.map(\.relationships) == [[], [], []])
    }

    @Test func periodAndRelationshipsFillFromTheSummary() {
        let summary = CatalogPlaceSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PLC-2MT40", subjectTypeID: "t", label: ""),
            names: ["Toronto"],
            dating: CatalogDating(kind: .span, low: year(1834), openHigh: true),
            datingProperties: [start, end],
            parents: ["Ontario", "Canada"],
            partOf: [
                rel(id: "uc", title: "Upper Canada", kind: "part_of", start: 1791, end: 1841),
                rel(id: "on", title: "Ontario", kind: "part_of", start: 1867),
            ],
            contains: (1...14).map { rel(id: "c\($0)", title: "Ward \($0)", kind: "contains") },
            predecessors: [rel(id: "york", title: "York", kind: "predecessor", start: 1793, end: 1834)],
            successors: []
        )
        let startField = dateField("start_date", year(1834), id: "start")
        let page = content(detail(label: "Toronto", fields: [startField], placeSummary: summary))
        #expect(page.chain == "Ontario, Canada")
        #expect(page.chainIsRecorded)
        // AC-1.6: a start alone is the start field's own row, worded by its role.
        #expect(page.rows[1].label == "Period")
        #expect(page.rows[1].shown.listedValues.map(\.text) == ["from 1834"])
        #expect(page.rows[1].provenanceContent(records: D.readOf(startField)).records.map(\.id) == ["start"])
        #expect(page.sections[0].relationships.map(\.relationship.title) == ["Upper Canada", "Ontario"])
        #expect(page.sections[0].relationships.map { PlaceRelationshipDisplay.line(for: $0.relationship, locale: en) } == ["1791–1841", "from 1867"])
        #expect(page.sections[1].relationships.count == PlaceDetailContent.containsVisibleLimit)
        #expect(page.sections[1].omittedCount == 2)
        #expect(page.sections[2].relationships.map(\.relationship.title) == ["York"])
        #expect(page.sections[2].relationships.map(\.role) == ["Succeeded"])
    }

    /// AC-1.5: a start and an end with no as-of is the span.
    @Test func aStartAndAnEndReadAsASpan() {
        let startField = dateField("start_date", year(1834), id: "start")
        let endField = dateField("end_date", year(1867), id: "end")
        let row = period([startField, endField], dating: CatalogDating(kind: .span, low: year(1834), high: year(1867)))
        #expect(row.label == "Period" && row.shown.lead == "1834–1867")
        #expect(row.provenanceContent(records: D.readOf(startField) + D.readOf(endField)).records.map(\.id) == ["start", "end"])
    }

    /// AC-1.1 to AC-1.4: an as-of dating's lead and the lines under it, the Event Date row's.
    @Test func periodRowReadsAnAsOfDating() {
        let startField = { (y: Int) in dateField("start_date", year(y), id: "start") }
        let endField = dateField("end_date", year(1901), id: "end")

        // AC-1.1: one as-of is the lead; its only line is the as-of itself.
        let only = period([asOfField([year(1850)])], dating: CatalogDating(kind: .asOf, low: year(1850), openLow: true, openHigh: true))
        #expect(only.label == "Period" && only.shown.lead == "as of 1850")
        #expect(only.shown.listedValues.map(\.text) == ["as of 1850"])

        // AC-1.2: a start the earlier as-of outvotes gives way to it.
        let both = period(
            [startField(1860), asOfField([year(1850), year(1871)])],
            dating: CatalogDating(kind: .asOf, low: year(1850), high: year(1871), openLow: true, openHigh: true)
        )
        #expect(both.shown.lead == "as of 1850–1871")
        #expect(both.shown.listedValues.map(\.text) == ["from 1860", "as of 1850", "as of 1871"])

        // AC-1.3: a start before the as-of closes the low side.
        let from = period(
            [startField(1801), asOfField([year(1871)])],
            dating: CatalogDating(kind: .asOf, low: year(1801), high: year(1871), openLow: false, openHigh: true)
        )
        #expect(from.shown.lead == "from 1801, as of 1871")
        #expect(from.shown.listedValues.map(\.text) == ["from 1801", "as of 1871"])

        // AC-1.4: an as-of before the end.
        let until = period(
            [asOfField([year(1850)]), endField],
            dating: CatalogDating(kind: .asOf, low: year(1850), high: year(1901), openLow: true, openHigh: false)
        )
        #expect(until.shown.lead == "as of 1850, until 1901")
        #expect(until.shown.listedValues.map(\.text) == ["as of 1850", "until 1901"])
    }

    /// PP-1, PP-2, PP-6: a Period row that lists lines draws and speaks its lead above them; a lone
    /// as-of line shows once.
    @Test func periodRowDrawsAndSpeaksItsLeadAboveItsLines() {
        let startField = { (y: Int) in dateField("start_date", year(y), id: "start") }
        let endField = dateField("end_date", year(1901), id: "end")

        let only = period([asOfField([year(1850)])], dating: CatalogDating(kind: .asOf, low: year(1850), openLow: true, openHigh: true))
        #expect(only.shown.leadAboveList)
        #expect(only.accessibilityLabel == "Period, as of 1850")

        let both = period(
            [startField(1860), asOfField([year(1850), year(1871)])],
            dating: CatalogDating(kind: .asOf, low: year(1850), high: year(1871), openLow: true, openHigh: true)
        )
        #expect(both.shown.leadAboveList)
        #expect(both.accessibilityLabel == "Period, as of 1850–1871; from 1860; as of 1850; as of 1871")

        let from = period(
            [startField(1801), asOfField([year(1871)])],
            dating: CatalogDating(kind: .asOf, low: year(1801), high: year(1871), openLow: false, openHigh: true)
        )
        #expect(from.shown.leadAboveList)
        #expect(from.accessibilityLabel == "Period, from 1801, as of 1871; from 1801; as of 1871")

        let until = period(
            [asOfField([year(1850)]), endField],
            dating: CatalogDating(kind: .asOf, low: year(1850), high: year(1901), openLow: true, openHigh: false)
        )
        #expect(until.shown.leadAboveList)
        #expect(until.accessibilityLabel == "Period, as of 1850, until 1901; as of 1850; until 1901")
    }

    /// AC-3.1, PP-6: a predecessor known only as of 1820 reads so, and the spoken row ends with it.
    @Test func aRelatedPlaceReadsItsAsOf() {
        let predecessor = rel(
            id: "old", title: "Old Lilienthal", kind: "predecessor",
            dating: CatalogDating(kind: .asOf, low: year(1820), openLow: true, openHigh: true)
        )
        #expect(PlaceRelationshipDisplay.line(for: predecessor, locale: en) == "as of 1820")
        #expect(PlaceRelationshipDisplay.spoken(predecessor, role: "Succeeded", locale: en) == "Old Lilienthal, Succeeded, as of 1820")
        #expect(PlaceRelationshipDisplay.line(for: rel(id: "bare", title: "Trupe", kind: "contains"), locale: en) == "")
    }

    /// AC-1.8, PP-4: the row's sheet holds the as-of records beside the start and end records.
    @Test func periodSheetHoldsTheAsOfRecords() {
        let startField = dateField("start_date", year(1860), id: "start")
        let asOfs = asOfField([year(1850), year(1871)])
        let row = period(
            [startField, asOfs],
            dating: CatalogDating(kind: .asOf, low: year(1850), high: year(1871), openLow: true, openHigh: true)
        )
        #expect(row.recordCount == 3)
        #expect(row.provenanceContent(records: D.readOf(startField) + D.readOf(asOfs)).records.map(\.id) == ["start", "as_of-1", "as_of-2"])
    }

    @Test func refTitleIsTheRef() {
        let page = content(detail())
        #expect(page.title == .ref("PLC-2MT40"))
        #expect(page.members == "1 record")
    }

    @Test func aPictureFillsTheGalleryAndLeadsTheHeader() {
        var source = detail()
        source.pictures = [D.picture("a", path: "objects/ab/cd.png", title: "Church photo", leads: true)]
        let page = content(source)
        #expect(page.gallery.title == L10n.Conclusions.picturesSection)
        #expect(page.gallery.tiles.count == 1)
        #expect(page.gallery.countLabel == "1 picture")
        #expect(page.gallery.tiles[0].citation.title == "Church photo")
        #expect(page.gallery.tiles[0].accessibilityLabel == "Picture from Church photo, thumbnail")
        #expect(page.gallery.choose == .placeThumbnail)
        #expect(page.thumbnail.imageRelPath == "objects/ab/cd.png")
        #expect(page.thumbnail.mark == .subjectPlace)
        #expect(page.thumbnail.label == L10n.Conclusions.placePictureThumb)
        #expect(page.thumbnail.imageLabel == "Picture from Church photo")
    }

    @Test func noPictureLeavesTheMarkAndNoGallery() {
        let page = content(detail())
        #expect(page.gallery.tiles.isEmpty)
        #expect(page.thumbnail.imageRelPath == "")
        #expect(page.thumbnail.label == L10n.Conclusions.placeNoImage)
        #expect(page.thumbnail.imageLabel == nil)
    }
}
