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

    @Test func factsJoinDropsEmptyParts() {
        #expect(L10n.DesignSystem.factsJoin(["Household", "", "as of 1901"]) == "Household · as of 1901")
        #expect(L10n.DesignSystem.factsJoin([]) == "")
    }

    @Test func factsJoinJoinsManyPartsInOrder() {
        var parts = (0..<60).map { "g\($0)" }
        parts.insert("", at: 30)
        #expect(L10n.DesignSystem.factsJoin(parts) == parts.filter { !$0.isEmpty }.joined(separator: " · "))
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

    /// The strings only the cards and the Citations control read sit under `L10n.EvidenceGraph`,
    /// with `evidenceGraph.` keys, and read the words they read under the composer.
    @Test func cardStringsKeepTheirWordsUnderTheGraph() {
        typealias Graph = L10n.EvidenceGraph
        let resources: [(LocalizedStringResource, String)] = [
            (Graph.artifactKindPDF, "PDF"),
            (Graph.artifactKindImage, "Image"),
            (Graph.artifactKindUnknown, "File"),
            (Graph.bridgeKindOther, "Connection"),
            (Graph.connectionTermNotChosen, "not chosen"),
            (Graph.subjectRequiredError, "Choose a subject."),
            (Graph.missingPropertyError, "Each observation needs a Property."),
            (Graph.invalidIntegerError, "Enter a whole number for the integer value."),
            (Graph.invalidDateError, "Enter a valid date for each date observation."),
            (Graph.unsupportedValueTypeError, "This Property type is not editable here yet."),
            (Graph.observationSaveFailed, "The observation could not be saved. Try again."),
            (Graph.sameSubjectTitle, "Pick two different subjects"),
            (Graph.sameSubjectBody, "A bridge joins two cards on the graph."),
            (Graph.refusedPairTitle, "No bridge joins this pair"),
            (Graph.refusedPairBody, "Choose a pair the evidence graph can draw."),
            (Graph.organizationPlaceTitle, "An organization and a place have no bridge"),
            (Graph.personPlaceTitle, "A person and a place have no bridge"),
            (Graph.twoEventsTitle, "Two events have no bridge"),
            (Graph.twoEventsBody, "Bridge each event to a person, a place or an organization."),
            (Graph.noCitationsCount, "No citations"),
        ]
        for (resource, english) in resources {
            #expect(resource.key.hasPrefix("evidenceGraph."))
            #expect(L10n.string(resource) == english)
        }
        #expect(Graph.artifactCitationCount(count: 0) == "No citations")
        #expect(Graph.artifactCitationCount(count: 3) == "3 citations")
        #expect(Graph.bridgeEndsReading(endA: "Ada", endB: "Leeds") == "Ada, Leeds")
        #expect(Graph.organizationPlaceBody(organization: "Smith household", place: "Leeds")
            == "Bridge Smith household to an event held at Leeds.")
        #expect(Graph.personPlaceBody(person: "Ada Byron", place: "Leeds")
            == "Record where Ada was born or lived as an observation on Ada Byron, or bridge Ada to an event held at Leeds.")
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
