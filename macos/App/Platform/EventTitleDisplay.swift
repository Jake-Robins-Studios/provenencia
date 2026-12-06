import Foundation

/// Event titles from the naming matrix (R4). Go chooses the rule and its
/// parts (`CatalogEventTitle`); this fills the rule's L10n template. It never
/// chooses a rule or a title source, so every surface of one layer titles an
/// Event the same way.
enum EventTitleDisplay {
    /// The summary's event type fills a title plan that omitted it. List,
    /// detail, and promote all title through this, so they can't disagree.
    /// The engine chose the source: `.name` draws the matrix title.
    static func titleSource(
        _ summary: CatalogEventSummary,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource {
        var title = summary.title
        if title.typeKey.isEmpty {
            title.typeKey = summary.eventTypeKey
            title.typeOrigin = summary.eventTypeOrigin
        }
        if title.typeLabel.isEmpty { title.typeLabel = summary.eventTypeLabel }
        return ConclusionSummaryDisplay.titleSource(
            summary.titleSource,
            entity: summary.entity,
            name: titleSource(title, locale: locale, orders: orders)
        )
    }

    static func title(
        _ summary: CatalogEventSummary,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        titleSource(summary, locale: locale, orders: orders).text
    }

    static func titleSource(
        _ title: CatalogEventTitle,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> PVTitleSource {
        let type = typeWord(title)
        switch title.rule {
        case .recordedName:
            return .name(title.recordedName)
        case .subject:
            return .name(L10n.EventTitle.ofOne(type: type, subject: subjectName(title, at: 0, orders: orders), locale: locale))
        case .couple:
            return .name(L10n.EventTitle.couple(
                type: type,
                a: subjectName(title, at: 0, orders: orders),
                b: subjectName(title, at: 1, orders: orders),
                locale: locale
            ))
        case .subjects:
            return .name(L10n.EventTitle.etAl(type: type, first: subjectName(title, at: 0, orders: orders), locale: locale))
        case .organization:
            return .name(L10n.EventTitle.ofOne(type: type, subject: organizationName(title, at: 0), locale: locale))
        case .organizationCouple:
            return .name(L10n.EventTitle.couple(
                type: type,
                a: organizationName(title, at: 0),
                b: organizationName(title, at: 1),
                locale: locale
            ))
        case .organizations:
            return .name(L10n.EventTitle.etAl(type: type, first: organizationName(title, at: 0), locale: locale))
        case .label:
            return .label(title.label)
        case .typeAtPlace:
            return .name(L10n.EventTitle.atPlace(type: type, place: title.place, locale: locale))
        case .type:
            return .name(L10n.EventTitle.unspecified(type: type.lowercased(with: locale), locale: locale))
        case .ref:
            return .ref(title.ref)
        }
    }

    static func title(
        _ title: CatalogEventTitle,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> String {
        titleSource(title, locale: locale, orders: orders).text
    }

    /// A subject's displayed name, or "unnamed person".
    private static func subjectName(_ title: CatalogEventTitle, at index: Int, orders: NameFormatOrders) -> String {
        guard title.subjects.indices.contains(index), let name = title.subjects[index] else {
            return L10n.string(L10n.EventTitle.unnamedPerson)
        }
        let text = NameValueDisplay.string(for: name, style: .natural, orders: orders)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? L10n.string(L10n.EventTitle.unnamedPerson) : text
    }

    /// An organization's title text; the rule is chosen only when it has one.
    private static func organizationName(_ title: CatalogEventTitle, at index: Int) -> String {
        title.organizations.indices.contains(index) ? title.organizations[index] : ""
    }

    /// Product name for the type key, else the catalog label, else the key.
    /// "Event" only when neither a key nor a label was recorded.
    private static func typeWord(_ title: CatalogEventTitle) -> String {
        let key = title.typeKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = title.typeLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty, label.isEmpty {
            return L10n.string(L10n.EventTitle.fallbackType)
        }
        let named = PropertyTermDisplay.name(
            key: key, origin: title.typeOrigin, propertyKey: SeededPropertyKey.eventType, catalogLabel: label
        )
        return named.isEmpty ? L10n.string(L10n.EventTitle.fallbackType) : named
    }
}
