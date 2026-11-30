import Foundation
import Testing
@testable import Provenencia

@Suite
struct DateValueSelectTests {
    @Test func calendarOptionsUseTheFourProductCalendars() {
        let values = DateValueSelectOptions.calendars.map(\.id)
        #expect(values == ["gregorian", "julian", "french-republican", "hebrew"])
        #expect(
            DateValueSelectOptions.calendars.map(\.label)
                == [
                    L10n.string(L10n.Dates.formCalendarGregorian),
                    L10n.string(L10n.Dates.formCalendarJulian),
                    L10n.string(L10n.Dates.formCalendarFrenchRepublican),
                    L10n.string(L10n.Dates.formCalendarHebrew),
                ]
        )
    }

    @Test func monthOptionsAreEmptyPlusOneThroughTwelve() {
        let months = DateValueSelectOptions.months(locale: Locale(identifier: "en_US"))
        #expect(months.map(\.id) == ["", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12"])
        #expect(months[0].label == L10n.string(L10n.Dates.formMonthNone))
        #expect(months[1].label == "January")
        #expect(months[12].label == "December")
    }

    @Test func monthOptionsFollowTheLocale() {
        let months = DateValueSelectOptions.months(locale: Locale(identifier: "fr_FR"))
        #expect(months[0].label == L10n.string(L10n.Dates.formMonthNone))
        #expect(months[1].label == "janvier")
        #expect(months[12].label == "décembre")
    }

    @Test func applyingAMonthOptionKeepsTheDraftValid() {
        var draft = DateValueDraft.empty()
        draft.startYear = 1880
        draft.startMonth = 3
        #expect(draft.startMonth == 3)
        #expect(draft.isValid)
    }

    @Test func monthAndDayCanBeSetWithoutAYear() {
        var draft = DateValueDraft.empty()
        draft.startMonth = 3
        draft.startDay = 14
        #expect(draft.startMonth == 3)
        #expect(draft.startDay == 14)
        #expect(draft.isValid)
    }
}
