import Foundation
import Testing
@testable import Provenencia

@Suite
struct L10nResolutionTests {
    @Test func stringMatchesFoundationResolution() {
        let resources = [
            L10n.DesignSystem.toastDismiss,
            L10n.DesignSystem.requiredMarker,
            L10n.EvidenceGraph.addProperty,
        ]
        for resource in resources {
            #expect(L10n.string(resource) == String(localized: resource))
        }
    }

    @Test func spokenJoinListFoldsTheTwoPartJoin() {
        #expect(L10n.DesignSystem.spokenJoin([]) == nil)
        #expect(L10n.DesignSystem.spokenJoin(["a"]) == "a")
        #expect(L10n.DesignSystem.spokenJoin(["a", "b", "c"])
            == L10n.DesignSystem.spokenJoin(L10n.DesignSystem.spokenJoin("a", "b"), "c"))
    }

    @Test func spokenJoinDropsEmptyParts() {
        #expect(L10n.DesignSystem.spokenJoin(["a", "", "b"]) == L10n.DesignSystem.spokenJoin("a", "b"))
        #expect(L10n.DesignSystem.spokenJoin(["", ""]) == nil)
    }

    @Test func formatFillsCatalogFormat() {
        #expect(
            L10n.EvidenceGraph.deleteAccessibility(kind: "Person", label: "Ada Lovelace", ref: "PER-1")
                == "Delete Person Ada Lovelace, PER-1"
        )
        #expect(L10n.DesignSystem.selectOptionPosition(current: 2, count: 5) == "2 of 5")
    }

    @Test func formerlyInterpolatedCopyFormatsItsArguments() {
        #expect(L10n.NameValue.partMoveUp(position: 3) == "Move part 3 up")
        #expect(L10n.CitationComposer.pasteHintSelected(lines: 4, page: 12) == "Pastes the 4 lines selected on page 12")
        #expect(L10n.SourceTypes.assignFieldNamed(field: "Author", type: "Census") == "Suggest Author for Census Sources")
        #expect(L10n.SourceTypes.listAccessibilityLabel(title: "Suggested fields", count: 1) == "Suggested fields, 1 field")
        #expect(L10n.SourceTypes.listAccessibilityLabel(title: "Suggested fields", count: 4) == "Suggested fields, 4 fields")
        #expect(L10n.Workspace.personCount(1) == "1 person")
        #expect(L10n.Workspace.personCount(3) == "3 persons")
        #expect(L10n.SourceTypes.usage(count: 0) == "no sources yet")
        #expect(L10n.SourceTypes.usage(count: 7) == "in use on 7 sources")
    }

    @Test func unpromoteCopyResolves() {
        #expect(L10n.string(L10n.Unpromote.button) == "Unpromote")
        #expect(L10n.string(L10n.Unpromote.keep) == "Keep promotion")
        #expect(L10n.Unpromote.confirmTitle(name: "James Robins") == "Unpromote James Robins?")
        #expect(
            L10n.Unpromote.confirmMessage(kind: .person)
                == "This promotion is removed. The cards stay on the graph, and the person stays."
        )
        #expect(
            L10n.Unpromote.confirmMessage(kind: .event)
                == "This promotion is removed. The cards stay on the graph, and the event stays."
        )
        #expect(
            L10n.Unpromote.confirmMessage(kind: .place)
                == "This promotion is removed. The cards stay on the graph, and the place stays."
        )
        #expect(L10n.Unpromote.unpromotedAnnouncement(name: "J. Weber") == "J. Weber unpromoted.")
        #expect(L10n.Unpromote.deletedAnnouncement(ref: "PER-8JD2L") == "PER-8JD2L deleted.")
        #expect(L10n.string(L10n.Unpromote.confirmBridgesHeader) == "Also unpromoted")
        #expect(L10n.string(L10n.Unpromote.confirmBridgesNote) == "The other end of each stays promoted.")
        #expect(
            L10n.Promote.duplicateBody(.event)
                == "These may be the same event. Combine them on the Evidence graph, or pick another target for one row."
        )
        #expect(L10n.Promote.openedFrom(name: "Gracie") == "Opened from Gracie")
    }

    @Test func promoteCountsUseSingularForms() {
        #expect(L10n.Promote.promotedTitle(promoted: 1, connections: 0) == "Promoted 1 subject and 0 connections")
        #expect(L10n.Promote.promotedTitle(promoted: 2, connections: 1) == "Promoted 2 subjects and 1 connection")
        #expect(L10n.Promote.promotedBody(skipped: 1) == "1 subject is still on the graph, not promoted yet")
        #expect(L10n.Promote.promotedBody(skipped: 3) == "3 subjects are still on the graph, not promoted yet")
        #expect(L10n.Promote.rowSummary(rows: 1, promoted: 1) == "1 row · 1 already promoted")
        #expect(L10n.Promote.rowSummary(rows: 4, promoted: 1) == "4 rows · 1 already promoted")
    }

    @Test func promoteDuplicateWarningsSayWhatIsSelected() {
        #expect(L10n.Promote.duplicateTitle(name: "Gracie", ref: "PER-1") == "Gracie has also been selected to be promoted to PER-1")
        #expect(L10n.Promote.duplicateNewTitle(name: "Gracie") == "Gracie has also been selected to be promoted as New and looks the same")
    }

    @Test func formatWithExplicitLocaleUsesIt() {
        #expect(
            L10n.Dates.displayBetween(start: "1850", end: "1860", locale: Locale(identifier: "en_US"))
                == "Between 1850 and 1860"
        )
    }

    @Test func formattingLocaleKeepsCurrentWhenLanguagesMatch() {
        let current = Locale(identifier: "en_CA")
        let locale = L10n.formattingLocale(current: current, resolvedLocalization: "en")
        #expect(locale.identifier == current.identifier)
    }

    @Test func formattingLocaleTakesResolvedLanguageAndKeepsRegion() {
        let locale = L10n.formattingLocale(current: Locale(identifier: "en_US"), resolvedLocalization: "fr")
        #expect(locale.language.languageCode == "fr")
        #expect(locale.region == "US")
    }

    @Test func formattingLocaleWithoutResolvedLocalizationIsCurrent() {
        let current = Locale(identifier: "de_DE")
        #expect(L10n.formattingLocale(current: current, resolvedLocalization: nil).identifier == current.identifier)
    }

    /// Guards against copy resolving through `String(localized: LocalizedStringResource)`,
    /// which re-parses the strings table on every call (~1.5 ms; 1,000 calls ≈ 1.5 s).
    /// The cached path takes a few milliseconds for the same work.
    @Test func formatDoesNotReparseTheStringsTable() {
        let start = ContinuousClock.now
        for index in 0..<1_000 {
            _ = L10n.EvidenceGraph.deleteAccessibility(kind: "Person", label: "Ada", ref: "PER-\(index)")
        }
        #expect(ContinuousClock.now - start < .milliseconds(250))
    }

    @Test func errorCodesHaveCopy() {
        let unknown = L10n.Errors.message(code: "internal.unknown")
        let expected = [
            "evidencegraphs.invalid": "That evidence graph isn’t valid.",
            "evidencegraphs.artifact_in_use": "Citations in this evidence graph still use an artifact you removed, so it stays linked.",
            "evidencegraphs.last_artifact": "An evidence graph needs at least one artifact.",
            "evidencegraphs.in_use": "Subjects still need this evidence graph.",
            "evidencegraphs.last_graph": "A source keeps at least one evidence graph.",
            "observations.other_graph": "That subject or artifact is in another evidence graph.",
        ]
        for (code, sentence) in expected {
            let message = L10n.Errors.message(code: code)
            #expect(message == sentence)
            #expect(message != unknown)
        }
    }

    @Test func depictionSaveErrorsHaveCopy() {
        let unknown = L10n.Errors.message(code: "internal.unknown")
        let image = L10n.Errors.message(code: "ingest.unsupported_image")
        let invalid = L10n.Errors.message(code: "depictionvalues.invalid")
        #expect(image == "The picture of that region couldn’t be read. Draw the region again, or try a smaller one.")
        #expect(invalid == "Invalid depiction value.")
        #expect(image != unknown)
        #expect(invalid != unknown)
    }

    @Test func missingForCitationCopy() {
        #expect(L10n.Sources.metadataMissingForCitation(names: "Jurisdiction") == "Missing for citation: Jurisdiction")
        let names = L10n.list(["Jurisdiction", "Election", "Repository"], locale: Locale(identifier: "en"))
        #expect(L10n.Sources.metadataMissingForCitation(names: names) == "Missing for citation: " + names)
        #expect(
            L10n.Sources.metadataMissingForCitationLabel(names: "Jurisdiction", ref: "ART-7K2QD")
                == "Missing for citation in ART-7K2QD: Jurisdiction"
        )
        #expect(L10n.string(L10n.Sources.metadataMissingForCitationHint) == "Opens its copy details")
        #expect(L10n.string(L10n.Sources.metadataMissingForCitationGraphHint) == "Opens its metadata")
    }

    @Test func boardRequirementCopy() {
        let field = { (id: String, label: String) in
            CatalogCitationOption(level: nil, field: catalogMetadataField(id, label: label), builtin: nil)
        }
        let folio = field("folio", "Folio")
        let pages = field("pages", "Pages")
        #expect(L10n.Sources.metadataRequirementName(field: "Jurisdiction", kind: .required) == "Jurisdiction, required for citation")
        #expect(
            L10n.Sources.metadataRequirementName(field: "Author", kind: .possiblyRequired)
                == "Author, possibly required for citation"
        )
        #expect(
            L10n.Sources.metadataRequirementName(field: "Jurisdiction", kind: .covered)
                == "Jurisdiction, required for citation, covered"
        )
        #expect(L10n.Sources.metadataRequirementName(field: "URL", kind: .optional) == "URL, optional, used in citation")
        #expect(L10n.Sources.metadataRequirementName(field: "URL", kind: nil) == "URL")
        #expect(L10n.string(L10n.Sources.metadataMarkName(.required)) == "Required")
        #expect(L10n.string(L10n.Sources.metadataMarkName(.possiblyRequired)) == "Possibly required")
        #expect(L10n.string(L10n.Sources.metadataMarkName(.covered)) == "Covered")
        #expect(L10n.string(L10n.Sources.metadataMarkName(.optional)) == "Optional")
        #expect(L10n.Sources.metadataMarksLegend("Required, Optional") == "Marks: Required, Optional")
        #expect(
            L10n.Sources.metadataNeededAlternatives(L10n.CitationFormats.optionNames([folio, pages]))
                == "Or fill in Folio, or Pages"
        )
        let neither = CatalogCitationOption(level: nil, field: nil, builtin: nil)
        #expect(L10n.CitationFormats.optionNames([pages, pages, neither]) == "Pages")
        #expect(L10n.CitationFormats.optionNames([neither]) == "")
        #expect(L10n.CitationFormats.optionName(pages) == "Pages")
        let chain = [
            CatalogCitationOption(level: .graph, field: catalogMetadataField("line", label: "Line"), builtin: nil),
            CatalogCitationOption(level: .source, field: catalogMetadataField("line", label: "Line"), builtin: nil),
        ]
        #expect(L10n.CitationFormats.missing(chain) == "Missing: Line on the Evidence graph, or on the Source")
    }
}
