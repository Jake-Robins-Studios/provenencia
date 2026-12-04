import Foundation

/// A conclusion summary's title, secondary line and ref, whatever its kind: the one switch over
/// person, event, place and organization summaries, so search hits, Promote's menus, the evidence sheet's pivots,
/// the Evidence graph's cards and the delete confirms name a record the same way. It is also the one
/// place a title source is drawn: the engine chooses which of name, label and ref titles a handle
/// (`core/conclusiontitle`); nothing in Swift chooses. Not a view.
enum ConclusionSummaryDisplay {
    /// Draws a title source. `.name` draws the kind's name, as the kind's display made it, and the
    /// ref when there is none; `.label` and `.ref` draw what was sent, untrimmed.
    static func titleSource(
        _ source: CatalogTitleSource,
        entity: CatalogCanonicalEntity,
        name: PVTitleSource?
    ) -> PVTitleSource {
        switch source {
        case .name:
            if let name, !name.text.isEmpty { return name }
            return .ref(entity.ref)
        case .label: return .label(entity.label)
        case .ref: return .ref(entity.ref)
        }
    }

    /// Draws a title source for a kind titled by its kept names: the first kept name, else the ref.
    static func titleSource(
        _ source: CatalogTitleSource,
        entity: CatalogCanonicalEntity,
        names: [String]
    ) -> PVTitleSource {
        titleSource(source, entity: entity, name: KeptNames.first(names).map { .name($0) })
    }

    /// A handle with no summary sent: its label, else its ref. With no name sent, those are all there is.
    static func unsummarized(_ entity: CatalogCanonicalEntity) -> PVTitleSource {
        let label = entity.label.trimmingCharacters(in: .whitespacesAndNewlines)
        return label.isEmpty ? .ref(entity.ref) : .label(label)
    }

    static func titleSource(
        _ summary: CatalogConclusionSummary,
        style: NameDisplayStyle = .natural,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource {
        switch summary {
        case .person(let person): PersonTitleDisplay.titleSource(person, style: style, orders: orders)
        case .event(let event): EventTitleDisplay.titleSource(event, locale: locale, orders: orders)
        case .place(let place): PlaceTitleDisplay.titleSource(place)
        case .organization(let organization):
            titleSource(organization.titleSource, entity: organization.entity, names: organization.names)
        }
    }

    /// The summary's title when the engine titled it by a name or a label, nil when it is titled
    /// by its ref (the ref is then shown alone).
    static func namedTitle(
        _ summary: CatalogConclusionSummary,
        style: NameDisplayStyle = .natural,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource? {
        let title = titleSource(summary, style: style, orders: orders)
        if case .ref = title { return nil }
        return title
    }

    /// The handle's title for a membership row, as its summary titles it: `.name` plain, `.label`
    /// italic. Nil when the handle is titled by its ref or has no summary; the row then keeps its
    /// *Open … page* copy, and Promote shows the ref alone.
    static func namedTitle(
        membership: CatalogSubjectMembership,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource? {
        guard let summary = membership.summary else { return nil }
        return namedTitle(summary, orders: orders)
    }

    static func title(
        _ summary: CatalogConclusionSummary,
        style: NameDisplayStyle = .natural,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        titleSource(summary, style: style, orders: orders).text
    }

    /// The line under the title: a person's life, an event's date and place, a place's chain, an organization's type.
    static func secondary(_ summary: CatalogConclusionSummary) -> String {
        switch summary {
        case .person(let person): PersonLifeDisplay.line(person)
        case .event(let event): EventSecondaryDisplay.line(event)
        case .place(let place):
            PlaceChainDisplay.line(parents: place.parents, candidates: place.parentsAreCandidates)
        case .organization(let organization): OrganizationTypeDisplay.line(organization)
        }
    }

    /// The summary's record ref.
    static func ref(_ summary: CatalogConclusionSummary) -> String {
        switch summary {
        case .person(let person): person.entity.ref
        case .event(let event): event.entity.ref
        case .place(let place): place.entity.ref
        case .organization(let organization): organization.entity.ref
        }
    }
}
