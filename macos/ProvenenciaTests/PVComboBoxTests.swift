import Foundation
import SwiftUI
import Testing
@testable import Provenencia

@Suite
struct PVComboBoxTests {
    @Test func optionSpokenLabelDefaultsToLabel() {
        #expect(PVComboBoxOption(value: "a", label: "A").spokenLabel == "A")
        #expect(PVComboBoxOption(value: "a", label: "A", spokenLabel: "A, person").spokenLabel == "A, person")
    }

    private var pool: [PVComboBoxOption] {
        [
            PVComboBoxOption(value: "f1", label: "Author", subtext: "author"),
            PVComboBoxOption(value: "f2", label: "Publication date", subtext: "publication-date"),
            PVComboBoxOption(value: "f3", label: "Publisher", subtext: "publisher"),
        ]
    }

    // MARK: Filtering

    @Test func emptyQueryKeepsEveryRow() {
        #expect(PVComboBoxMatch.filter(pool, query: "   ").map(\.value) == ["f1", "f2", "f3"])
    }

    @Test func filterMatchesLabelOrSubtextAsSubstring() {
        // "date" is only reachable mid-token, so this must not be a prefix match.
        #expect(PVComboBoxMatch.filter(pool, query: "date").map(\.value) == ["f2"])
        #expect(PVComboBoxMatch.filter(pool, query: "publi").map(\.value) == ["f2", "f3"])
        // The key alone finds the row, even though the label reads differently.
        #expect(PVComboBoxMatch.filter(pool, query: "publication-").map(\.value) == ["f2"])
    }

    @Test func filterIgnoresCaseAndDiacritics() {
        let accented = [PVComboBoxOption(value: "p1", label: "Ó Riain"), PVComboBoxOption(value: "p2", label: "Smith")]
        #expect(PVComboBoxMatch.filter(accented, query: "o ri").map(\.value) == ["p1"])
        #expect(PVComboBoxMatch.filter(accented, query: "SMITH").map(\.value) == ["p2"])
    }

    @Test func filterIgnoresWordBreaksAndPunctuation() {
        let rows = [PVComboBoxOption(value: "a", label: "Godfather"), PVComboBoxOption(value: "b", label: "Godmother")]
        #expect(PVComboBoxMatch.filter(rows, query: "god-f").map(\.value) == ["a"])
        #expect(PVComboBoxMatch.filter(rows, query: "-").map(\.value) == ["a", "b"])
    }

    @Test func aPinnedRowIsLastAndNeverFiltered() {
        let pinned = PVComboBoxOption(value: "new-term", label: "New term…")
        let terms = [PVComboBoxOption(value: "father", label: "Father"), PVComboBoxOption(value: "mother", label: "Mother")]
        // No match leaves it alone; a match lists it after the matches; no query lists it after every row.
        #expect(PVComboBoxMatch.filter(terms, query: "zz", pinned: pinned).map(\.value) == ["new-term"])
        #expect(PVComboBoxMatch.filter(terms, query: "fa", pinned: pinned).map(\.value) == ["father", "new-term"])
        #expect(PVComboBoxMatch.filter(terms, query: "", pinned: pinned).map(\.value) == ["father", "mother", "new-term"])
        #expect(PVComboBoxMatch.filter(terms, query: "fa", pinned: nil).map(\.value) == ["father"])
        // An unfiltered list (no query, or a remote one) takes it last too, and it is never the checked row.
        #expect(PVComboBoxMatch.listed(terms, pinned: pinned).map(\.value) == ["father", "mother", "new-term"])
        #expect(PVComboBoxMatch.listed(terms, pinned: nil).map(\.value) == ["father", "mother"])
        #expect(PVComboBoxMatch.isPinned(pinned, pinned: pinned) && !PVComboBoxMatch.isPinned(terms[0], pinned: pinned))
        // Running it hands the typed text over and writes no selection; a value row is selected.
        #expect(PVComboBoxMatch.pick(pinned, pinned: pinned, typedQuery: " fa ") == .pinned(typed: "fa"))
        #expect(PVComboBoxMatch.pick(terms[0], pinned: pinned, typedQuery: "fa") == .select(terms[0]))
        // Tab skips it.
        #expect(!PVComboBoxMatch.tabTakes(pinned, pinned: pinned))
        #expect(PVComboBoxMatch.tabTakes(terms[0], pinned: pinned))
        // Return with it as the only row commits its index.
        #expect(PVComboBoxMatch.returnAction(activeIndex: 0, optionCount: 1, query: "zz", committedLabel: "") == .commit(0))
    }

    @Test func filterWithNoHitsReturnsNothing() {
        #expect(PVComboBoxMatch.filter(pool, query: "nomatch").isEmpty)
    }

    @Test func prefixOutranksALaterWordWhichOutranksAMidWordMatch() {
        let rows = [
            PVComboBoxOption(value: "g", label: "grandparent"),
            PVComboBoxOption(value: "p", label: "parent"),
            PVComboBoxOption(value: "s", label: "step-parent"),
            PVComboBoxOption(value: "k", label: "kinship", subtext: "parental"),
        ]
        #expect(PVComboBoxMatch.filter(rows, query: "par").map(\.value) == ["p", "s", "g", "k"])
    }

    @Test func orderInsideABandStaysTheCallerOrder() {
        let rows = [
            PVComboBoxOption(value: "a", label: "parentage"),
            PVComboBoxOption(value: "b", label: "parent"),
            PVComboBoxOption(value: "c", label: "step parent"),
            PVComboBoxOption(value: "d", label: "foster-parent"),
        ]
        #expect(PVComboBoxMatch.filter(rows, query: "par").map(\.value) == ["a", "b", "c", "d"])
    }

    // MARK: Remote results

    @Test func aRestoreIsReportedOnlyToRemoteCallers() {
        #expect(PVComboBoxMatch.reportsRestore(isRemote: true, old: "Pol", new: ""))
        #expect(PVComboBoxMatch.reportsRestore(isRemote: true, old: "", new: "") == false)
        #expect(PVComboBoxMatch.reportsRestore(isRemote: false, old: "Pol", new: "") == false)
    }

    // MARK: Return

    /// Return commits a highlighted row, reaches the form only when the field
    /// shows its pick, and otherwise does nothing.
    @Test(arguments: [
        ("highlighted row", 1, "pub", "Author", PVComboBoxMatch.ReturnAction.commit(1)),
        ("untouched, or typed back to the label", -1, "Author", "Author", .submit),
        ("cleared with a pick", -1, "", "Author", .swallow),
        ("cleared with no pick", -1, "", "", .submit),
        ("text matching nothing", -1, "zzz", "Author", .swallow),
        ("text matching nothing, no pick", -1, "zzz", "", .swallow),
    ])
    func returnPassesOnOnlyWhenTheFieldShowsItsPick(
        _ name: String, _ activeIndex: Int, _ query: String, _ committedLabel: String,
        _ expected: PVComboBoxMatch.ReturnAction
    ) {
        let action = PVComboBoxMatch.returnAction(
            activeIndex: activeIndex, optionCount: 3, query: query, committedLabel: committedLabel
        )
        #expect(action == expected, "\(name)")
    }

    // MARK: Highlight

    @Test func highlightMarksTheMatchedSpanOnly() {
        let marked = PVComboBoxHighlight.attributed("Publication date", query: "date")
        let runs = marked.runs.map { run in
            (
                String(marked[run.range].characters),
                run[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self]
            )
        }
        #expect(runs.map(\.0) == ["Publication ", "date"])
        #expect(runs[0].1 == nil)
        #expect(runs[1].1 == PVColor.markBackground)
    }

    @Test func highlightMarksTheKeyedSpan() {
        let marked = PVComboBoxHighlight.attributed("God-father", query: "godf")
        let runs = marked.runs.map { run in
            (
                String(marked[run.range].characters),
                run[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self]
            )
        }
        #expect(runs.filter { $0.1 != nil }.map(\.0) == ["God-f"])
    }

    @Test func highlightMatchesCaseInsensitively() {
        let marked = PVComboBoxHighlight.attributed("Author", query: "AUTH")
        let runs = marked.runs.map { String(marked[$0.range].characters) }
        #expect(runs == ["Auth", "or"])
    }

    @Test func highlightLeavesTextAloneWithoutAQuery() {
        let marked = PVComboBoxHighlight.attributed("Author", query: "  ")
        #expect(marked.runs.count == 1)
        #expect(String(marked.characters) == "Author")
    }

    @Test func highlightLeavesTextAloneWhenTheQueryIsAbsent() {
        let marked = PVComboBoxHighlight.attributed("Author", query: "zz")
        #expect(marked.runs.count == 1)
    }
}
