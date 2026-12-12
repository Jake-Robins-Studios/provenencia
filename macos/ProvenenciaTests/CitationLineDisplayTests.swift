import Foundation
import Testing
@testable import Provenencia

@MainActor
struct CitationLineDisplayTests {
    private func listed(
        label: String = "", transcription: String = "", pageLabel: String = "",
        locatorJSON: String = #"{"version":1,"selectors":[{"type":"artifact"}]}"#
    ) -> CatalogListedCitation {
        CatalogListedCitation(
            citation: CatalogCitation(
                id: "c1", ref: "CIT-7K2QM", artifactID: "a1", locatorJSON: locatorJSON,
                transcription: transcription, description: label,
                transcriptionUncertain: false, transcriptionNote: ""
            ),
            observationCount: 3,
            pageLabel: pageLabel
        )
    }

    /// T-13 (D-17): a select's closed Citation reads its ref and label, else its first line.
    @Test func closedLabelReadsRefAndLabel() {
        #expect(CitationLineDisplay.closedLabel(listed(label: "Census, Hale household"))
            == L10n.CitationComposer.citationClosed("CIT-7K2QM", "Census, Hale household"))
        #expect(CitationLineDisplay.closedLabel(listed(transcription: "John Hale, 34\nFarmer"))
            == L10n.CitationComposer.citationClosed("CIT-7K2QM", "John Hale, 34"))
        #expect(CitationLineDisplay.closedLabel(listed())
            == L10n.CitationComposer.citationClosed("CIT-7K2QM", L10n.string(L10n.CitationComposer.noTranscriptionLine)))
    }

    /// T-13 (D-17): the locator words are the Citation's own printed page, the file page and the region.
    @Test func locatorWordsReadOwnPage() {
        func words(pageLabel: String, _ json: String) -> String {
            CitationLineDisplay.locatorWords(listed(pageLabel: pageLabel, locatorJSON: json))
        }
        let region = L10n.string(L10n.CitationComposer.menuRegion)
        func joined(_ parts: String...) -> String { parts.joined(separator: " · ") }
        let page2 = #"{"version":1,"selectors":[{"type":"page","artifact_page":2}]}"#
        let page3 = #"{"version":1,"selectors":[{"type":"page","artifact_page":3}]}"#
        let page40 = #"{"version":1,"selectors":[{"type":"page","artifact_page":40}]}"#
        #expect(words(pageLabel: "2", page2) == joined(CitationLineDisplay.printedPage("2"), CitationLineDisplay.filePage(2)))
        #expect(words(pageLabel: "", page3) == CitationLineDisplay.filePage(3))
        #expect(words(pageLabel: "", page40) == CitationLineDisplay.filePage(40))
        #expect(
            words(pageLabel: "23", RegionFixtures.locatorJSON(points: RegionFixtures.smallSquare, page: 37))
                == joined(CitationLineDisplay.printedPage("23"), CitationLineDisplay.filePage(37), region)
        )
        #expect(words(pageLabel: "", #"{"version":1,"selectors":[{"type":"artifact"}]}"#) == "")
        // The locator's own page_label is not read: the Citation's Page value is the printed page.
        #expect(words(pageLabel: "", #"{"version":1,"selectors":[{"type":"page","page_label":"15"}]}"#) == "")
    }
}
