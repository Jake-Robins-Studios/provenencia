import Foundation

/// The text a row says about a Source's published date, in one place: a date
/// whose line is empty counts as undated. `PVPublishedDate` and the Copy Source
/// form read `line`; the Source page header reads `shown(_:)`.
enum SourceDateText {
    static func line(_ date: CatalogDateValueInput?, locale: Locale = .autoupdatingCurrent) -> String? {
        guard let date else { return nil }
        let line = DateRowDisplay.line(date: date, locale: locale)
        return line.isEmpty ? nil : line
    }

    /// A Source's date has an answer: a date that reads, or Unknown (the record gives none). The stored,
    /// settled Source, as boards read `hasValue`.
    static func answered(_ source: CatalogSource, locale: Locale = .autoupdatingCurrent) -> Bool {
        line(source.date, locale: locale) != nil || source.dateMark == .unknown
    }

    /// What the Source page header says of the date: the engine's printed form for a marked date ("n.d.",
    /// "[12 March 1880]"), else the date's line; nil when there is nothing to say.
    static func shown(_ source: CatalogSource, locale: Locale = .autoupdatingCurrent) -> String? {
        let text = MetadataDisplayText.shown(
            displayText: source.dateDisplayText,
            valueText: line(source.date, locale: locale) ?? "",
            mark: source.dateMark
        )
        return text.isEmpty ? nil : text
    }

    /// What VoiceOver reads for a marked date in the header ("Published date, unknown: n.d."); nil for an
    /// unmarked one, which reads as it draws.
    static func spokenHeader(_ source: CatalogSource, locale: Locale = .autoupdatingCurrent) -> String? {
        MetadataDisplayText.spoken(
            field: L10n.string(L10n.Sources.sourceDateDialogTitle),
            displayText: source.dateDisplayText,
            valueText: line(source.date, locale: locale) ?? "",
            mark: source.dateMark
        )
    }

    static func help(_ date: CatalogDateValueInput?, locale: Locale = .autoupdatingCurrent) -> String? {
        line(date, locale: locale).map(L10n.PublishedDate.help(date:))
    }

    static func spoken(_ date: CatalogDateValueInput?, locale: Locale = .autoupdatingCurrent) -> String {
        line(date, locale: locale).map(L10n.PublishedDate.spoken(date:))
            ?? L10n.string(L10n.PublishedDate.noneSpoken)
    }

    /// What VoiceOver reads for a Source's row: the record's facts, then its ref.
    static func spokenRow(
        title: String, type: String, ref: String, date: CatalogDateValueInput?,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        L10n.DesignSystem.spokenJoin([title, type, spoken(date, locale: locale), ref]) ?? title
    }
}
