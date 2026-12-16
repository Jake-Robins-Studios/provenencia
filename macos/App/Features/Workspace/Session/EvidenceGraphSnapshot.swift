import Foundation

/// Primary subject kinds drawn on the Evidence graph (S6-02).
enum EvidencePrimaryKind: String, Sendable, Equatable, CaseIterable {
    case person
    case event
    case place
    case organization
}

/// Bridge / association kinds drawn as mid-cards (S6-04).
enum EvidenceBridgeKind: String, Sendable, Equatable, CaseIterable {
    case relationship
    case participation
    case location
    case placeRelationship = "place_relationship"
    case organizationMembership = "organization_membership"
    case organizationParticipation = "organization_participation"
}

/// A primary subject with a persisted grid position for the Evidence graph.
struct EvidenceGraphPlacedSubject: Identifiable, Sendable, Equatable {
    var id: String { subject.id }
    var subject: CatalogSubject
    var kind: EvidencePrimaryKind
    var typeLabel: String
    var gridX: Int64
    var gridY: Int64
    /// True when the subject has at least one Observation on this graph.
    var isCited: Bool
    /// Observations about this subject (property summaries for card rows).
    var observations: [CatalogObservation] = []
    /// The handle this subject belongs to (accepted Identity Claim), or nil.
    var membership: CatalogSubjectMembership?

    /// An Event's title as Go chose it from this Source's citations (its
    /// subject-role participations and locations), by the same naming matrix
    /// as Event summaries. Nil for people and places, and until Go has titled it.
    var eventTitle: CatalogEventTitle?

    /// An Event's dating as Go chose it from this Source's date, start, end and
    /// as-of Observations. Nil for people and places, and until Go has dated it.
    var eventDating: CatalogEventDating?

    /// What the subject is called where it is promoted: its first asserted
    /// naming Observation (a Person's structured name, a Place's `toponym`), else
    /// its working label, else its ref. An Event uses its Go-chosen title.
    /// The date is not part of the title.
    var displayName: String {
        displayName(orders: NameFormatOrders())
    }

    func displayName(orders: NameFormatOrders) -> String {
        Self.displayName(
            subject: subject,
            kind: kind,
            observations: observations,
            eventTitle: eventTitle,
            orders: orders
        )
    }

    /// The name rule behind ``displayName(orders:)`` for a Subject that is not placed on a
    /// graph (a Person handle's member listed on the Sources section). The Observations are
    /// ranked in the card's order among those that name it, so the first is the card's.
    static func displayName(
        subject: CatalogSubject,
        kind: EvidencePrimaryKind,
        observations: [CatalogObservation],
        eventTitle: CatalogEventTitle?,
        orders: NameFormatOrders
    ) -> String {
        if kind == .event, let eventTitle {
            return EventTitleDisplay.title(eventTitle, orders: orders)
        }
        let naming = Self.namingValue(for: kind, orders: orders)
        let named = observations.lazy
            .compactMap { observation in naming(observation).map { (observation, $0) } }
            .min { EvidenceGraphSnapshot.observationDisplayOrder($0.0, $1.0) }
        if let named { return named.1 }
        return subject.trimmedLabel ?? subject.ref
    }

    /// An Event's date as the Events list lists it, without the words the source gave for it: Go's
    /// dating of this Source's date, start, end and as-of Observations. Empty for people and
    /// places, and for an event with none.
    var dateLine: String {
        guard kind == .event, let eventDating else { return "" }
        return DateRowDisplay.line(dating: eventDating, includesPhrase: false)
    }

    /// The value of an asserted Observation that names a subject of this kind.
    private static func namingValue(
        for kind: EvidencePrimaryKind,
        orders: NameFormatOrders
    ) -> (CatalogObservation) -> String? {
        guard let key = kind.descriptor.namingPropertyKey else { return { _ in nil } }
        return { observation in
            guard observation.polarity != "negative", observation.propertyKey == key else { return nil }
            let trimmed = ObservationValueDisplay.string(for: observation, orders: orders)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }
}

/// A bridge subject with position and provisional endpoint ids (S6-04).
struct EvidenceGraphPlacedBridge: Identifiable, Sendable, Equatable {
    var id: String { subject.id }
    var subject: CatalogSubject
    var kind: EvidenceBridgeKind
    var typeLabel: String
    var gridX: Int64
    var gridY: Int64
    /// True when the bridge subject has at least one Observation on this graph.
    var isCited: Bool = false
    /// Observations about this bridge (edge Properties + disambiguation terms).
    var observations: [CatalogObservation] = []
    /// Provisional A/B endpoint subject ids (app-local until Citations exist).
    var endpointAID: String?
    var endpointBID: String?
    /// The association handle this bridge belongs to, or nil (filed from S9-28).
    var membership: CatalogSubjectMembership?
    /// The engine rule that connects a bridge of this kind, read once in `build`; nil until the
    /// rules load. Its term and sentence Properties are the card's.
    let rule: CatalogConnectRule?
}

/// Catalog rows for one Evidence graph. Types stay on
/// `propertiesWorkspace` so a citation save does not reload vocabulary.
struct EvidenceGraphRows: Sendable, Equatable {
    var graphId: String
    var subjects: [CatalogSubject]
    /// The cells read with the content: a fallback for a card the positions key does not hold yet.
    /// A move never writes them; the graph's positions key does.
    var positions: [CatalogSubjectPosition]
    var observations: [CatalogObservation]
    /// Accepted handles of promoted subjects; absent subjects are unpromoted.
    var memberships: [CatalogSubjectMembership]
    /// Go's title and dating for each Event Subject, keyed by Subject id.
    var eventTitles: [String: CatalogSourceEventTitle]

    init(
        graphId: String,
        subjects: [CatalogSubject] = [],
        positions: [CatalogSubjectPosition] = [],
        observations: [CatalogObservation] = [],
        memberships: [CatalogSubjectMembership] = [],
        eventTitles: [String: CatalogSourceEventTitle] = [:]
    ) {
        self.graphId = graphId
        self.subjects = subjects
        self.positions = positions
        self.observations = observations
        self.memberships = memberships
        self.eventTitles = eventTitles
    }
}

extension EvidenceGraphRows {
    /// Writes one Observation write's row into the graph. Returns false and changes nothing when
    /// the graph already holds the row (an equal row). A new row lands at the end: a card's rows
    /// sort in `EvidenceGraphSnapshot.build`.
    @discardableResult
    mutating func write(_ write: CatalogEvidenceGraphWrite) -> Bool {
        switch write {
        case .observation(let row):
            return observations.upsert(row)
        }
    }
}

extension EvidenceGraphRows: CatalogRemovableRows {
    /// Drops the Observations a write deleted; another entity holds no rows here.
    mutating func removeRows(of entity: CatalogDeletedEntity, ids: Set<String>) -> Bool {
        switch entity {
        case .observation:
            return observations.removeAll(ids: ids)
        case .handle, .evidenceGraph, .metadataField, .source, .sourceType, .artifact, .sourceNote:
            return false
        }
    }
}

/// The two lists of a graph's rows that follow an Observation write apart from the rows:
/// the memberships behind a card's footer and Promote's anchor, and Go's Event titles.
struct EvidenceGraphTitles: Sendable, Equatable {
    var memberships: [CatalogSubjectMembership]
    var eventTitles: [String: CatalogSourceEventTitle]

    /// Reads both lists of the graph together. The one place that reads them: the graph key's
    /// loader and its titles refresh.
    static func read(store: any GenealogyStore, projectDir: String, graphID: String) async throws -> Self {
        async let memberships = store.listSubjectMemberships(projectDir: projectDir, graphID: graphID)
        async let eventTitles = store.listEvidenceGraphEventTitles(projectDir: projectDir, graphID: graphID)
        return Self(memberships: try await memberships, eventTitles: try await eventTitles)
    }
}

extension EvidenceGraphRows: CatalogPageValue {
    /// The handles the graph's cards and Promote title: its memberships' handles.
    var inputs: CatalogPageInputs {
        CatalogPageInputs(handles: Set(memberships.map(\.entity.id)))
    }
}

/// One Evidence graph's payload (primaries + bridges + positions).
struct EvidenceGraphSnapshot: Sendable, Equatable {
    var graphId: String
    var subjects: [EvidenceGraphPlacedSubject]
    var bridges: [EvidenceGraphPlacedBridge]

    init(
        graphId: String,
        subjects: [EvidenceGraphPlacedSubject] = [],
        bridges: [EvidenceGraphPlacedBridge] = []
    ) {
        self.graphId = graphId
        self.subjects = subjects
        self.bridges = bridges
    }

    /// The primary card for a Subject id, or nil.
    func primary(id: String) -> EvidenceGraphPlacedSubject? {
        subjects.first { $0.id == id }
    }

    /// The bridge card for a Subject id, or nil.
    func bridge(id: String) -> EvidenceGraphPlacedBridge? {
        bridges.first { $0.id == id }
    }

    /// The rows card `id` holds: a primary's Observations, or a bridge's extra rows (not its sentence's).
    /// Nil when the graph has no such card.
    func cardObservations(id: String) -> [CatalogObservation]? {
        if let primary = primary(id: id) { return primary.observations }
        if let bridge = bridge(id: id) { return EvidenceCitedPropertyMarks.extraObservations(of: bridge) }
        return nil
    }

    /// The saved row `observationID` the card for `subjectID` holds (``cardObservations(id:)``). Nil when
    /// the card or the row is not there.
    func savedRow(_ observationID: String, onCard subjectID: String) -> CatalogObservation? {
        cardObservations(id: subjectID)?.first { $0.id == observationID }
    }

    /// The same cards with each one at its cell in `cells` (by Subject id); a card `cells` does not
    /// hold keeps the cell it has. Adds and drops no card.
    func placed(at cells: [String: CatalogGridCell]) -> EvidenceGraphSnapshot {
        var next = self
        for index in next.subjects.indices {
            if let cell = cells[next.subjects[index].id] {
                next.subjects[index].gridX = cell.gridX
                next.subjects[index].gridY = cell.gridY
            }
        }
        for index in next.bridges.indices {
            if let cell = cells[next.bridges[index].id] {
                next.bridges[index].gridX = cell.gridX
                next.bridges[index].gridY = cell.gridY
            }
        }
        return next
    }

    /// Joins catalog rows with subject types. Unplaced subjects and `source`
    /// types are omitted. Endpoint ids come from cited `value_subject_id` on
    /// the matching connect rule's edge Properties.
    static func build(
        rows: EvidenceGraphRows,
        types: [CatalogSubjectType],
        rules: [CatalogConnectRule]
    ) -> EvidenceGraphSnapshot {
        build(
            graphId: rows.graphId,
            subjects: rows.subjects,
            positions: rows.positions,
            types: types,
            observations: rows.observations,
            memberships: rows.memberships,
            eventTitles: rows.eventTitles,
            rules: rules
        )
    }

    /// Joins catalog rows into placed primaries and bridges. Unplaced subjects
    /// and `source` types are omitted. Endpoint ids come from cited
    /// `value_subject_id` on the matching connect rule's edges.
    ///
    /// Each card's Observations are sorted with ``observationDisplayOrder``
    /// (label, then key, then ref). Do not change that order: conflict
    /// brackets join adjacent same-key rows, and a different sort splits
    /// a competing Property into one-row marks.
    static func build(
        graphId: String,
        subjects: [CatalogSubject],
        positions: [CatalogSubjectPosition],
        types: [CatalogSubjectType],
        observations: [CatalogObservation] = [],
        memberships: [CatalogSubjectMembership] = [],
        eventTitles: [String: CatalogSourceEventTitle] = [:],
        rules: [CatalogConnectRule] = []
    ) -> EvidenceGraphSnapshot {
        let typeByID = Dictionary(uniqueKeysWithValues: types.map { ($0.id, $0) })
        let membershipBySubject = Dictionary(
            memberships.map { ($0.subjectID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let cellBySubject = positions.cellsBySubject
        let observationsBySubject = Dictionary(grouping: observations, by: \.subjectID)

        var placed: [EvidenceGraphPlacedSubject] = []
        var placedBridges: [EvidenceGraphPlacedBridge] = []
        placed.reserveCapacity(subjects.count)
        placedBridges.reserveCapacity(subjects.count)

        for subject in subjects {
            guard let type = typeByID[subject.subjectTypeID],
                  let position = cellBySubject[subject.id]
            else { continue }

            if let kind = EvidencePrimaryKind(rawValue: type.key) {
                // Keep this sort. Conflict brackets join adjacent same-key
                // rows; changing order can split a run into one-row marks.
                let subjectObservations = (observationsBySubject[subject.id] ?? [])
                    .sorted(by: Self.observationDisplayOrder)
                placed.append(
                    EvidenceGraphPlacedSubject(
                        subject: subject,
                        kind: kind,
                        typeLabel: type.label,
                        gridX: position.gridX,
                        gridY: position.gridY,
                        isCited: !subjectObservations.isEmpty,
                        observations: subjectObservations,
                        membership: membershipBySubject[subject.id],
                        eventTitle: kind == .event ? eventTitles[subject.id]?.title : nil,
                        eventDating: kind == .event ? eventTitles[subject.id]?.dating : nil
                    )
                )
            } else if let kind = EvidenceBridgeKind(rawValue: type.key) {
                let subjectObservations = (observationsBySubject[subject.id] ?? [])
                    .sorted(by: Self.observationDisplayOrder)
                let rule = CatalogConnectRule.bridge(kind.rawValue, in: rules)
                let ends = Self.citedEndpoints(
                    rule: rule,
                    observations: subjectObservations
                )
                placedBridges.append(
                    EvidenceGraphPlacedBridge(
                        subject: subject,
                        kind: kind,
                        typeLabel: type.label,
                        gridX: position.gridX,
                        gridY: position.gridY,
                        isCited: !subjectObservations.isEmpty,
                        observations: subjectObservations,
                        endpointAID: ends.a,
                        endpointBID: ends.b,
                        membership: membershipBySubject[subject.id],
                        rule: rule
                    )
                )
            }
        }

        placed.sort { lhs, rhs in
            let labelCompare = lhs.subject.label.localizedStandardCompare(rhs.subject.label)
            if labelCompare != .orderedSame { return labelCompare == .orderedAscending }
            return lhs.subject.ref.localizedStandardCompare(rhs.subject.ref) == .orderedAscending
        }
        placedBridges.sort { lhs, rhs in
            let labelCompare = lhs.subject.label.localizedStandardCompare(rhs.subject.label)
            if labelCompare != .orderedSame { return labelCompare == .orderedAscending }
            return lhs.subject.ref.localizedStandardCompare(rhs.subject.ref) == .orderedAscending
        }
        return EvidenceGraphSnapshot(graphId: graphId, subjects: placed, bridges: placedBridges)
    }

    /// Cited A/B endpoints from the matching rule's `edges` (A then B).
    static func citedEndpoints(
        rule: CatalogConnectRule?,
        observations: [CatalogObservation]
    ) -> (a: String?, b: String?) {
        func subjectID(for key: String) -> String? {
            let id = observations.first(where: { $0.propertyKey == key })?.valueSubjectID
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return id.isEmpty ? nil : id
        }
        let edges = rule?.edges ?? []
        let a = edges.first.map { subjectID(for: $0.propertyKey) } ?? nil
        let b = edges.dropFirst().first.map { subjectID(for: $0.propertyKey) } ?? nil
        return (a.flatMap { $0 }, b.flatMap { $0 })
    }

    /// Card row order: property label A→Z, then key, then Observation ref.
    /// Same-key rows must stay adjacent so `EvidenceCitedPropertyMarks.conflictRuns`
    /// can paint one bracket per competing Property.
    fileprivate static func observationDisplayOrder(
        _ lhs: CatalogObservation,
        _ rhs: CatalogObservation
    ) -> Bool {
        let labelCompare = lhs.propertyLabel.localizedStandardCompare(rhs.propertyLabel)
        if labelCompare != .orderedSame { return labelCompare == .orderedAscending }
        let keyCompare = lhs.propertyKey.localizedStandardCompare(rhs.propertyKey)
        if keyCompare != .orderedSame { return keyCompare == .orderedAscending }
        return lhs.ref.localizedStandardCompare(rhs.ref) == .orderedAscending
    }

}

