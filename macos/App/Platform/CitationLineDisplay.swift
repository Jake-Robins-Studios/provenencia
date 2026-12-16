import Foundation

extension CatalogCitationRender {
    /// True when the format rendered nothing: no runs. The one test of an empty render.
    var isEmpty: Bool { runs.isEmpty }

    /// The runs joined, each italic run marked `.emphasized` (as `NameDisplay.styled` marks a word),
    /// for `PVTitleText.italicizingEmphasis` to draw and the clipboard to write as rich text.
    var styled: AttributedString {
        var out = AttributedString()
        for run in runs {
            var piece = AttributedString(run.text)
            if run.italic {
                piece[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = .emphasized
            }
            out += piece
        }
        return out
    }
}

/// A record's citation line: "Source, Artifact, Citation, page" (S13-11). Today's line: the fallback for a
/// Source type with no full citation format, and the line its other callers draw
/// (`docs/citation-formats.md` § Rendering, "No full format, no text"). Also the words of a listed
/// Citation (``listed(_:)``), which the composer's Citation menu and the Evidence graph's Citations
/// control share.
enum CitationLineDisplay {
    /// A citation line in its two caption halves (S13-14 D-3).
    struct Parts: Equatable {
        /// The Source's title; not trimmed, as the old caption was not.
        var title: String
        /// The Artifact label, Citation label and page, joined as in `line`; "" when none.
        var detail: String
        /// `title` then `detail`: the whole citation line.
        var line: String
    }

    /// A listed Citation's words, the one text rule every list of Citations reads: the
    /// composer's Citation menu and the Evidence graph's Citations control.
    struct ListedText: Equatable {
        var ref: String
        /// The Citation's label, trimmed; "" when it has none.
        var label: String
        /// The transcription's lines, each trimmed, the empty ones dropped, joined with " — "; "" when none.
        var transcription: String
        /// The first of those lines; nil when there is none.
        var firstLine: String?
        /// How many Observations cite the Citation.
        var observationCount = 0

        /// ``observationCount`` in the composer's words: "12 observations", "No observations".
        var observationWords: String {
            L10n.CitationComposer.citationStepperCount(count: observationCount)
        }
    }

    /// The words of one listed Citation (see ``ListedText``): the Citation's own, with how many
    /// Observations cite it.
    static func listed(_ listed: CatalogListedCitation) -> ListedText {
        var text = Self.listed(listed.citation)
        text.observationCount = listed.observationCount
        return text
    }

    /// The words of one Citation (see ``ListedText``), with no Observation count.
    static func listed(_ citation: CatalogCitation) -> ListedText {
        let lines = citation.transcription
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return ListedText(
            ref: citation.ref,
            label: citation.description.trimmingCharacters(in: .whitespacesAndNewlines),
            transcription: lines.joined(separator: " — "),
            firstLine: lines.first
        )
    }

    /// A listed Citation's locator words: the Citation's own printed page, the file page and the
    /// region, each when present, as "p. 23 · image 37 · region". The printed page is the listed
    /// Citation's own Page value, empty when it has none; the locator's own `page_label` is not read.
    static func locatorWords(_ listed: CatalogListedCitation) -> String {
        let locator = CitationLocatorDraft.decode(listed.citation.locatorJSON)
        var parts: [String] = []
        if !listed.pageLabel.isEmpty {
            parts.append(printedPage(listed.pageLabel))
        }
        if let page = locator.page {
            parts.append(filePage(page))
        }
        if locator.region != nil {
            parts.append(L10n.string(L10n.CitationMenuRow.menuRegion))
        }
        return L10n.DesignSystem.factsJoin(parts)
    }

    /// A listed Citation closed in a select: its ref and its label, or its first transcription line
    /// when it has no label, or the note that it has none.
    static func closedLabel(_ listed: CatalogListedCitation) -> String {
        closedLabel(listed.citation)
    }

    /// A Citation closed in a select or a sheet's Citation line.
    static func closedLabel(_ citation: CatalogCitation) -> String {
        let text = listed(citation)
        if !text.label.isEmpty {
            return L10n.CitationMenuRow.citationClosed(text.ref, text.label)
        }
        return L10n.CitationMenuRow.citationClosed(
            text.ref,
            text.firstLine ?? L10n.string(L10n.CitationMenuRow.noTranscriptionLine)
        )
    }

    /// The page the original prints: "p. 23". The one home of these words; the citation menus use it too.
    static func printedPage(_ label: String) -> String {
        L10n.Conclusions.citationPagePrinted(label)
    }

    /// The page of the file: "image 37".
    static func filePage(_ page: Int) -> String {
        L10n.Conclusions.citationPageImage(page)
    }

    /// A record's citation line, split into the title and the rest. The Source's title, the Artifact label, the Citation label and the page, each trimmed and dropped when empty. The page is the printed label ("p. 23") else the image number ("image 37").
    static func parts(_ outcome: CatalogReconcilerOutcome) -> Parts {
        let pageLabel = outcome.pageLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        let page: String
        if !pageLabel.isEmpty {
            page = printedPage(pageLabel)
        } else if outcome.artifactPage > 0 {
            page = filePage(outcome.artifactPage)
        } else {
            page = ""
        }
        let separator = L10n.string(L10n.Conclusions.citationLineSeparator)
        func joined(_ pieces: [String]) -> String {
            pieces
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: separator)
        }
        let title = outcome.sourceTitle
        return Parts(
            title: title,
            detail: joined([outcome.artifactLabel, outcome.citationLabel, page]),
            line: joined([title, outcome.artifactLabel, outcome.citationLabel, page])
        )
    }
}
