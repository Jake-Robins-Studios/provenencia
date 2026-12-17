import Foundation

/// One field row on a Conclusion detail page (board S9-D5
/// `ReconciledValueRow`): label · lead value · state · support · disclosures.
struct ReconciledValueRowModel: Equatable, Identifiable {
    /// The handle a derived value is read from.
    struct Opens: Equatable {
        var location: WorkspaceLocation
        /// Tooltip and spoken label of the open control.
        var label: String
    }

    /// What the row's records are read with: the sheet asks for them by
    /// `provenanceRequest(entityID:)` when it opens.
    private enum RecordsSource: Equatable {
        case field(CatalogConclusionField)
        case spanning([CatalogConclusionField])
        case derived(owners: [CatalogOwnerField], shownOwnerID: String?, kind: CatalogDerivedRowKind?)
    }

    /// How the row's spoken label is built from what it lists.
    private enum Voice: Equatable {
        /// The label, the value and the field's state (`ReconciledValueDisplay.accessibilityLabel`).
        case field(CatalogConclusionField?)
        /// The label and the value alone (a span or listed dates over several fields).
        case joined
    }

    var id: String
    var label: String
    /// What the row's value line shows: the lead, every kept value of a
    /// multi-valued field, the state and the empty text.
    var shown: PVProvenanceSheetContent.Shown
    var count: String?
    var against: String?
    var otherValuesLabel: String?
    var otherValues: [PVProvenanceSheetContent.Value]
    var accessibilityLabel: String
    /// A derived row opens the Event or Place it is read from. Nil otherwise.
    var opens: Opens?
    private var source: RecordsSource
    private var voice: Voice
    private var locale: Locale
    private var orders: NameFormatOrders

    /// How a long list of lines folds: the first 20, then 50 more a press.
    static let listFold = PagedFold(limit: 20, minimumHidden: 2)

    /// Whether the row offers the provenance sheet: it has records, whatever its value line says.
    var hasRecords: Bool { recordCount > 0 }

    /// How many records sit behind the row.
    var recordCount: Int {
        switch source {
        case .field(let field): field.recordCounts.records
        case .spanning(let fields): fields.reduce(0) { $0 + $1.recordCounts.records }
        case .derived(let owners, _, _): owners.reduce(0) { $0 + $1.field.recordCounts.records }
        }
    }

    init(
        field: CatalogConclusionField,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) {
        let shown = PVProvenanceSheetContent.Shown(field: field, locale: locale, orders: orders)
        id = field.propertyID
        label = field.label
        self.shown = shown
        count = ReconciledValueDisplay.countLine(field)
        against = ReconciledValueDisplay.againstLine(field)
        otherValuesLabel = ReconciledValueDisplay.otherValuesLabel(field)
        otherValues = ReconciledValueDisplay.otherValues(field).map {
            PVProvenanceSheetContent.value($0, propertyKey: field.propertyKey, locale: locale, orders: orders)
        }
        accessibilityLabel = ReconciledValueDisplay.accessibilityLabel(label: field.label, lead: Self.spokenValue(shown), field: field)
        source = .field(field)
        voice = .field(field)
        self.locale = locale
        self.orders = orders
    }

    /// What VoiceOver says for the row's value: the first `lines` lines of a list, joined (after the
    /// lead when `leadAboveList`), else the lead. A single role line speaks its own words (`as of 10 Jan 1990`), not the dating's.
    static func spokenValue(_ shown: PVProvenanceSheetContent.Shown, lines: Int = listFold.limit) -> String? {
        if shown.listedValues.count > 1 {
            let lead = shown.leadAboveList ? [shown.lead].compactMap { $0 } : []
            return (lead + shown.listedValues.prefix(lines).map(\.text)).joined(separator: "; ")
        }
        if let only = shown.listedValues.first, only.styled != nil { return only.text }
        return shown.lead
    }

    /// The row under another label, speaking what it shows.
    func relabeled(_ label: String, field: CatalogConclusionField?) -> Self {
        var row = self
        row.label = label
        row.voice = .field(field)
        row.accessibilityLabel = row.accessibilityLabel(pages: 0)
        return row
    }

    /// What VoiceOver says for the row once `pages` pages of its list are revealed: the lines the
    /// fold shows then. At no pages, the first 20.
    func accessibilityLabel(pages: Int) -> String {
        let lines = Self.listFold.shown(shown.listedValues, pages: pages).shown.count
        let lead = Self.spokenValue(shown, lines: lines)
        switch voice {
        case .field(let field):
            return ReconciledValueDisplay.accessibilityLabel(label: label, lead: lead, field: field)
        case .joined:
            let mixed = shown.badge == .mixed ? L10n.string(L10n.ProvenanceSheet.badgeMixed) : nil
            return lead.flatMap { L10n.DesignSystem.spokenJoin([label, $0] + [mixed].compactMap { $0 }) }
                ?? ReconciledValueDisplay.accessibilityLabel(label: label, lead: nil, field: nil)
        }
    }

    /// What the row's sheet asks the engine to read, from the page's entity: the row's field, its
    /// fields in order, or the Person's life row. Nil for a row with no records or a life row with
    /// no kind.
    func provenanceRequest(entityID: String) -> CatalogProvenanceRequest? {
        guard hasRecords else { return nil }
        switch source {
        case .field(let field):
            return .fields([CatalogProvenancePair(ownerID: entityID, propertyID: field.propertyID)])
        case .spanning(let fields):
            return .fields(fields.map { CatalogProvenancePair(ownerID: entityID, propertyID: $0.propertyID) })
        case .derived(_, _, let kind):
            return kind.map { .derived(personID: entityID, kind: $0) }
        }
    }

    /// The sheet content of the row: its header from the row, its records from the sheet's read
    /// (`records`, none until it answers). The row's label and shown value go in, so a relabelled row
    /// and its sheet cannot disagree. A field the read left out has no records.
    func provenanceContent(records: [CatalogOwnerField]) -> PVProvenanceSheetContent {
        func read(_ field: CatalogConclusionField) -> CatalogConclusionField? {
            records.first { $0.field.propertyID == field.propertyID }?.field
        }
        switch source {
        case .field(let field):
            return PVProvenanceSheetContent(
                field: field, recordsField: read(field), recordCount: recordCount,
                title: label, shown: shown, locale: locale, orders: orders
            )
        case .spanning(let fields):
            return .spanning(
                recordFields: fields.compactMap(read), recordCount: recordCount,
                title: label, shown: shown, locale: locale, orders: orders
            )
        case .derived(let owners, let shownOwnerID, let kind):
            return .derived(
                owners: records,
                ownerCount: PVProvenanceSheetContent.ownerGroups(owners, shownOwnerID: shownOwnerID).count,
                recordCount: recordCount, shownOwnerID: shownOwnerID, kind: kind,
                title: label, shown: shown, locale: locale, orders: orders
            )
        }
    }

    /// One Date row whose lead is a start–end span, or whose `listed` lines are
    /// the dates behind an as-of dating. Its sheet lists every record on those
    /// properties. The span is not one property's reconciled state, so it
    /// carries no badge.
    static func spanning(
        id: String,
        label: String,
        lead: String?,
        emptyText: String,
        fields: [CatalogConclusionField],
        listed: [PVProvenanceSheetContent.Value] = [],
        locale: Locale
    ) -> Self {
        let lead = lead.flatMap { $0.isEmpty ? nil : $0 }
        let shown = PVProvenanceSheetContent.Shown(
            face: .date, lead: lead, listedValues: listed, emptyText: emptyText, badge: nil
        )
        var row = Self(
            id: id, label: label,
            shown: shown,
            count: nil, against: nil, otherValuesLabel: nil, otherValues: [],
            accessibilityLabel: "",
            source: .spanning(fields), voice: .joined, locale: locale, orders: NameFormatOrders()
        )
        row.accessibilityLabel = row.accessibilityLabel(pages: 0)
        return row
    }

    /// A dating row (an Event's Date row, a Place's Period row), following the dating Go chose and the
    /// Properties it names behind it (`properties`); Swift picks no key. An as-of dating lists the
    /// start, each kept as-of and the end as lines, and its provenance sheet holds every record behind
    /// them. A span with one field behind it is that field's row, its values worded by the field's role
    /// (`from 1849`), so a row whose header says which end it is says it too. Any other dating is one
    /// field's row, or, over several fields, one row whose lead is the dating and whose provenance sheet
    /// holds their records. `leadAboveList` draws and speaks an as-of row's lead above its lines. Stated
    /// empty when nothing is recorded; `dating` nil is no dating read.
    static func dating(
        id: String,
        label: String,
        emptyText: String,
        dating: CatalogDating?,
        properties: [CatalogDatingProperty],
        fields: [CatalogConclusionField],
        leadAboveList: Bool = false,
        locale: Locale
    ) -> Self {
        guard let dating else {
            return .empty(id: id, label: label, face: .date, emptyText: emptyText)
        }
        let behind: [(property: CatalogDatingProperty, field: CatalogConclusionField)] =
            properties.compactMap { property in
                fields.first { $0.propertyKey == property.key && $0.hasRecords }
                    .map { (property, $0) }
            }
        let lead = DateRowDisplay.line(dating: dating, locale: locale)
        if dating.kind == .asOf {
            var row = Self.spanning(
                id: id, label: label, lead: lead, emptyText: emptyText, fields: behind.map(\.field),
                listed: behind.flatMap { datingLines($0.field, role: $0.property.role, locale: locale) },
                locale: locale
            )
            row.shown.leadAboveList = leadAboveList
            row.accessibilityLabel = row.accessibilityLabel(pages: 0)
            return row
        }
        if behind.count == 1, let only = behind.first {
            var row = Self(field: only.field, locale: locale)
            if dating.kind == .span {
                row.shown.listedValues = datingLines(only.field, role: only.property.role, locale: locale)
            }
            return row.relabeled(label, field: only.field)
        }
        if behind.isEmpty, lead.isEmpty {
            return .empty(id: id, label: label, face: .date, emptyText: emptyText)
        }
        return .spanning(id: id, label: label, lead: lead, emptyText: emptyText, fields: behind.map(\.field), locale: locale)
    }

    /// A field's lines on a dating row: every displayed value of a multiple field, else the first
    /// displayed value (a start or an end, even when mixed), each worded by the field's role.
    private static func datingLines(
        _ field: CatalogConclusionField,
        role: CatalogDatingProperty.Role,
        locale: Locale
    ) -> [PVProvenanceSheetContent.Value] {
        let words: DateRowDisplay.Role
        switch role {
        case .occurrence: words = .plain
        case .start: words = .from
        case .asOf: words = .asOf
        case .end: words = .until
        }
        let shown = field.state == .multiple ? field.displayedValues : Array(field.displayedValues.prefix(1))
        return PVProvenanceSheetContent.listed(shown, propertyKey: field.propertyKey, role: words, locale: locale)
    }

    /// A date or place read off the canonical graph. A kept count above 1 is
    /// the mixed badge. Its sheet lists the owning handles' fields: the shown
    /// owner's first, each under a group line when there are several or when
    /// the group is not the shown owner's, and only the shown owner's records
    /// in primary ink.
    static func derived(
        id: String,
        label: String,
        face: PVProvenanceFace,
        lead: String,
        emptyText: String,
        mixed: Bool,
        opens: Opens? = nil,
        owners: [CatalogOwnerField] = [],
        shownOwnerID: String? = nil,
        kind: CatalogDerivedRowKind? = nil,
        locale: Locale = .autoupdatingCurrent,
        orders: NameFormatOrders = NameFormatOrders()
    ) -> Self {
        let lead = lead.isEmpty ? nil : lead
        var row = Self(
            id: id, label: label,
            shown: .init(face: face, lead: lead, emptyText: emptyText, badge: mixed && lead != nil ? .mixed : nil),
            count: nil, against: nil, otherValuesLabel: nil, otherValues: [],
            accessibilityLabel: "",
            source: .derived(owners: owners, shownOwnerID: shownOwnerID, kind: kind), voice: .joined,
            locale: locale, orders: orders
        )
        row.accessibilityLabel = row.accessibilityLabel(pages: 0)
        row.opens = opens
        return row
    }

    /// The row of a Property under the page's own label: every kept value of the field is listed. A
    /// field with no records, or none at all, states that none is recorded.
    static func recorded(
        _ field: CatalogConclusionField?,
        id: String,
        label: String,
        emptyText: String,
        locale: Locale
    ) -> Self {
        guard let field, field.hasRecords else {
            return .empty(id: id, label: label, face: .text, emptyText: emptyText)
        }
        var row = Self(field: field, locale: locale)
        row.shown.emptyText = emptyText
        return row.relabeled(label, field: field)
    }

    /// A row with nothing behind it yet.
    static func empty(id: String, label: String, face: PVProvenanceFace, emptyText: String) -> Self {
        var row = Self(
            id: id, label: label,
            shown: .init(face: face, lead: nil, emptyText: emptyText, badge: nil),
            count: nil, against: nil, otherValuesLabel: nil, otherValues: [],
            accessibilityLabel: "",
            source: .spanning([]), voice: .joined, locale: .autoupdatingCurrent, orders: NameFormatOrders()
        )
        row.accessibilityLabel = row.accessibilityLabel(pages: 0)
        return row
    }

    private init(
        id: String, label: String, shown: PVProvenanceSheetContent.Shown, count: String?, against: String?,
        otherValuesLabel: String?, otherValues: [PVProvenanceSheetContent.Value],
        accessibilityLabel: String, source: RecordsSource, voice: Voice, locale: Locale, orders: NameFormatOrders
    ) {
        self.id = id
        self.label = label
        self.shown = shown
        self.count = count
        self.against = against
        self.otherValuesLabel = otherValuesLabel
        self.otherValues = otherValues
        self.accessibilityLabel = accessibilityLabel
        self.source = source
        self.voice = voice
        self.locale = locale
        self.orders = orders
    }
}

extension ReconciledValueRowModel.Opens {
    /// The Event a birth or death date is read from.
    static func event(_ entity: CatalogCanonicalEntity) -> Self {
        let label = entity.label.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self(
            location: .conclusionDetail(.event, entityId: entity.id, ref: entity.ref, title: label.isEmpty ? nil : label),
            label: L10n.string(L10n.Conclusions.openEvent)
        )
    }

    /// The Place a place name is read from.
    static func place(_ place: CatalogChainedPlace) -> Self {
        let title = PlaceTitleDisplay.titleSource(place).text
        return Self(
            location: .conclusionDetail(.place, entityId: place.entity.id, ref: place.entity.ref, title: title),
            label: L10n.Conclusions.openPlace(title)
        )
    }
}
