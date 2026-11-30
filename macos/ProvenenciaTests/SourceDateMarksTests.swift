import Foundation
import Testing
@testable import Provenencia

/// The Source date's two marks: the draft rules the dialog and the sheets share, and how the header reads a
/// marked date (the engine's printed form, never Swift's own).
@Suite
struct SourceDateMarksTests {
    private func draft(year: Int32?) -> DateValueDraft {
        var draft = DateValueDraft.empty()
        draft.startYear = year
        return draft
    }

    private func source(
        date: CatalogDateValueInput? = nil, mark: CatalogValueMark? = nil, displayText: String = ""
    ) -> CatalogSource {
        CatalogSource(
            id: "s1", ref: "SRC-AAAAA", sourceTypeID: "t", title: "Letter", description: "",
            date: date, dateMark: mark, dateDisplayText: displayText
        )
    }

    private let march1880 = CatalogDateValueInput(kind: "point", startYear: 1880, startMonth: 3, startDay: 12)

    @Test func rules() {
        #expect(SourceDateMarks.ticked(.unknown, on: true) == .unknown)
        #expect(SourceDateMarks.ticked(.unknown, on: false) == nil)
        #expect(SourceDateMarks.ticked(.supplied, on: true) == .supplied)
        #expect(SourceDateMarks.ticked(.supplied, on: false) == nil)

        #expect(SourceDateMarks.formIsOff(.unknown))
        #expect(!SourceDateMarks.formIsOff(.supplied))
        #expect(!SourceDateMarks.formIsOff(nil))

        #expect(SourceDateMarks.sentDate(draft(year: 1880), mark: .unknown) == nil)
        #expect(SourceDateMarks.sentDate(draft(year: 1880), mark: .supplied)?.startYear == 1880)
        #expect(SourceDateMarks.sentDate(draft(year: 1880), mark: nil)?.startYear == 1880)
        #expect(SourceDateMarks.sentDate(draft(year: nil), mark: .supplied) == nil)

        #expect(SourceDateMarks.waitsForDate(draft(year: nil), mark: .supplied))
        #expect(!SourceDateMarks.waitsForDate(draft(year: 1880), mark: .supplied))
        #expect(!SourceDateMarks.waitsForDate(draft(year: nil), mark: .unknown))
        #expect(!SourceDateMarks.waitsForDate(draft(year: nil), mark: nil))

        var date = draft(year: 1880)
        var mark: CatalogValueMark? = .supplied
        SourceDateMarks.clear(date: &date, mark: &mark)
        #expect(date.isBlank && mark == nil)
    }

    @Test func headerText() {
        let unknown = source(mark: .unknown, displayText: "n.d.")
        #expect(SourceDateText.shown(unknown) == "n.d.")
        #expect(SourceDateText.answered(unknown))
        #expect(SourceDateText.spokenHeader(unknown) == "Published date, unknown: n.d.")

        let supplied = source(date: march1880, mark: .supplied, displayText: "[12 March 1880]")
        #expect(SourceDateText.shown(supplied) == "[12 March 1880]")
        #expect(SourceDateText.spokenHeader(supplied) == "Published date, supplied: [12 March 1880]")

        // A fixture without the engine's text reads "Unknown", never an empty header.
        #expect(SourceDateText.shown(source(mark: .unknown)) == L10n.string(L10n.Sources.metadataUnknownValue))

        let plain = source(date: march1880)
        #expect(SourceDateText.shown(plain) == SourceDateText.line(march1880))
        #expect(SourceDateText.answered(plain))
        #expect(SourceDateText.spokenHeader(plain) == nil)

        let undated = source()
        #expect(SourceDateText.shown(undated) == nil)
        #expect(!SourceDateText.answered(undated))
    }
}
