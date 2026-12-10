import Foundation

/// Distinguishes Source detail vs Evidence graph vs citation composer under the same `sourceId`.
/// Sidebar selection still uses `WorkspaceSection.sources` for both; this field
/// is for place identity / history / host routing only.
enum SourceSurface: String, Codable, Sendable, Equatable {
    case page
    case graph
    /// Citation composer place (Add property / connect handoff / edit citation).
    case citationComposer
    /// Promote flow place (S9-11): file `subjectId` onto a new or existing handle.
    case promote
}

/// How a composer location asks to open, when a Citation plus a Subject alone ("open the
/// Citation") does not say. Legacy history decodes as nil. S19-07 adds `newCitation`.
enum CitationComposerEntryKind: String, Codable, Sendable, Equatable {
    /// A card's Add property: the New observation dialog for the Subject, on the Citation
    /// the location names (or a new one when it names none).
    case addProperty
}

/// Result of reconciling a destination model to a navigation `WorkspaceLocation`.
/// Views map `.missingDeepId` to `navigation.fallbackToSectionRoot()`.
enum WorkspaceLocationReconcile: Equatable, Sendable {
    /// Wrong section, or blocked (e.g. add form open).
    case ignored
    /// Model state now matches the location (including section list root).
    case applied
    /// Deep id was requested but absent from the catalog after load.
    case missingDeepId
}

/// A restoreable workspace place: sidebar destination plus optional deep
/// location (Source page, vocabulary row, …). Persisted in navigation history.
/// See `docs/deployment-plan/archive/spike-3/navigation-history.md`.
struct WorkspaceLocation: Codable, Equatable, Sendable {
    var section: WorkspaceSection
    var sourceId: String?
    /// The Evidence graph of a graph, citationComposer or promote surface. A
    /// location of one of those surfaces without it is the Source page.
    var graphId: String?
    var fieldId: String?
    var typeId: String?
    /// The Subject a graph or the citation composer opens on: a graph selects and
    /// centers it, the composer scopes to it (`sourceSurface == .citationComposer`).
    var subjectId: String?
    /// Existing Citation when editing from a property row; nil for create.
    var citationId: String?
    /// The Artifact a composer or graph entry shows; the composer and the graph write it back with
    /// `replaceCurrent` so `PlaceRegistry` names its Citation list.
    var artifactId: String?
    /// Observation to focus when opening an existing Citation (pencil).
    var observationId: String?
    /// Connect-prefill endpoints when `sourceSurface == .citationComposer` and `subjectId` is nil.
    var connectFromSubjectId: String?
    var connectToSubjectId: String?
    var connectBridgeTypeKey: String?
    /// Properties type-strip category when `section == .properties`; nil is “All properties”.
    var subjectTypeKey: String?
    /// Properties inspector row when `section == .properties`.
    var propertyId: String?
    /// Canonical handle (Person / Event / Place) for a Conclude detail place.
    var entityId: String?
    /// Page vs Evidence graph vs composer when `section == .sources` and `sourceId` is set.
    /// Legacy history without this key, or a graph surface without `graphId`, decodes as `.page`.
    var sourceSurface: SourceSurface
    /// Promote opened from the graph's Promote all control, with every subject
    /// already expanded. Card Promote leaves this false. Legacy history decodes as false.
    var promoteAll: Bool
    /// How a composer entry opens; nil for the entries a Citation or a Subject alone describes.
    /// Legacy history decodes as nil.
    var composerEntry: CitationComposerEntryKind?
    /// Denormalized jump-menu cache; ignored for navigation identity.
    var ref: String?
    /// Denormalized jump-menu cache; ignored for navigation identity.
    /// For the citation composer this is the **subject scope** (card label), not the Source title.
    var title: String?
    /// Denormalized Source title, the Source crumb's label while the Sources list has no value
    /// (composer, Promote); ignored for navigation identity.
    var sourceTitle: String?
    /// How the entry was left: the list's selected row, the y of the scroll view, the open Source,
    /// the record page's section anchor. Ignored for navigation identity, like `title` and `ref`.
    /// Stamped on the entry being left; a push starts clean. A missing or unreadable key in an older
    /// history file decodes as empty, which opens the page at its top.
    var revisit: WorkspaceRevisit
    /// The section of a record page that is open (Person: Vitals, Family, …). Part of
    /// identity: a section is a place. Nil is the first section the kind offers, so a
    /// link without a section and one to the first section are equal.
    private(set) var pageSection: ConclusionPageSection?

    /// The section the page shows: the stored one, else the first the kind offers. Nil for a
    /// location with no entity or a kind without sections. The place, the page and the fill
    /// all read this.
    var openPageSection: ConclusionPageSection? {
        guard entityId != nil else { return nil }
        return pageSection ?? ConclusionPageSection.offered(by: section).first
    }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case section, sourceId, graphId, fieldId, typeId, subjectId, citationId, artifactId, observationId
        case connectFromSubjectId, connectToSubjectId, connectBridgeTypeKey
        case subjectTypeKey, propertyId, entityId
        case sourceSurface, promoteAll, composerEntry, ref, title, sourceTitle, pageSection
    }

    init(
        section: WorkspaceSection,
        sourceId: String? = nil,
        graphId: String? = nil,
        fieldId: String? = nil,
        typeId: String? = nil,
        subjectId: String? = nil,
        citationId: String? = nil,
        artifactId: String? = nil,
        observationId: String? = nil,
        connectFromSubjectId: String? = nil,
        connectToSubjectId: String? = nil,
        connectBridgeTypeKey: String? = nil,
        composerEntry: CitationComposerEntryKind? = nil,
        subjectTypeKey: String? = nil,
        propertyId: String? = nil,
        entityId: String? = nil,
        pageSection: ConclusionPageSection? = nil,
        sourceSurface: SourceSurface = .page,
        promoteAll: Bool = false,
        ref: String? = nil,
        title: String? = nil,
        sourceTitle: String? = nil,
        revisit: WorkspaceRevisit = WorkspaceRevisit()
    ) {
        self.section = section
        self.sourceId = Self.nilIfEmpty(sourceId)
        self.graphId = Self.nilIfEmpty(graphId)
        self.fieldId = Self.nilIfEmpty(fieldId)
        self.typeId = Self.nilIfEmpty(typeId)
        self.subjectId = Self.nilIfEmpty(subjectId)
        self.citationId = Self.nilIfEmpty(citationId)
        self.artifactId = Self.nilIfEmpty(artifactId)
        self.observationId = Self.nilIfEmpty(observationId)
        self.connectFromSubjectId = Self.nilIfEmpty(connectFromSubjectId)
        self.connectToSubjectId = Self.nilIfEmpty(connectToSubjectId)
        self.connectBridgeTypeKey = Self.nilIfEmpty(connectBridgeTypeKey)
        self.composerEntry = composerEntry
        self.subjectTypeKey = Self.nilIfEmpty(subjectTypeKey)
        self.propertyId = Self.nilIfEmpty(propertyId)
        self.entityId = Self.nilIfEmpty(entityId)
        self.pageSection = Self.normalizedPageSection(pageSection, section: section, entityId: self.entityId)
        self.sourceSurface = Self.normalizedSurface(sourceSurface, graphId: self.graphId)
        self.promoteAll = promoteAll
        self.ref = Self.nilIfEmpty(ref)
        self.title = Self.nilIfEmpty(title)
        self.sourceTitle = Self.nilIfEmpty(sourceTitle)
        self.revisit = revisit
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        section = try container.decode(WorkspaceSection.self, forKey: .section)
        sourceId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .sourceId))
        graphId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .graphId))
        fieldId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .fieldId))
        typeId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .typeId))
        subjectId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .subjectId))
        citationId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .citationId))
        artifactId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .artifactId))
        observationId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .observationId))
        connectFromSubjectId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .connectFromSubjectId))
        connectToSubjectId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .connectToSubjectId))
        connectBridgeTypeKey = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .connectBridgeTypeKey))
        subjectTypeKey = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .subjectTypeKey))
        propertyId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .propertyId))
        entityId = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .entityId))
        pageSection = Self.normalizedPageSection(
            try container.decodeIfPresent(String.self, forKey: .pageSection).flatMap(ConclusionPageSection.init(rawValue:)),
            section: section,
            entityId: entityId
        )
        sourceSurface = Self.normalizedSurface(
            try container.decodeIfPresent(SourceSurface.self, forKey: .sourceSurface) ?? .page,
            graphId: graphId
        )
        promoteAll = try container.decodeIfPresent(Bool.self, forKey: .promoteAll) ?? false
        composerEntry = try container.decodeIfPresent(CitationComposerEntryKind.self, forKey: .composerEntry)
        ref = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .ref))
        title = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .title))
        sourceTitle = Self.nilIfEmpty(try container.decodeIfPresent(String.self, forKey: .sourceTitle))
        revisit = try WorkspaceRevisit(from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(section, forKey: .section)
        try container.encodeIfPresent(sourceId, forKey: .sourceId)
        try container.encodeIfPresent(graphId, forKey: .graphId)
        try container.encodeIfPresent(fieldId, forKey: .fieldId)
        try container.encodeIfPresent(typeId, forKey: .typeId)
        try container.encodeIfPresent(subjectId, forKey: .subjectId)
        try container.encodeIfPresent(citationId, forKey: .citationId)
        try container.encodeIfPresent(artifactId, forKey: .artifactId)
        try container.encodeIfPresent(observationId, forKey: .observationId)
        try container.encodeIfPresent(connectFromSubjectId, forKey: .connectFromSubjectId)
        try container.encodeIfPresent(connectToSubjectId, forKey: .connectToSubjectId)
        try container.encodeIfPresent(connectBridgeTypeKey, forKey: .connectBridgeTypeKey)
        try container.encodeIfPresent(subjectTypeKey, forKey: .subjectTypeKey)
        try container.encodeIfPresent(propertyId, forKey: .propertyId)
        try container.encodeIfPresent(entityId, forKey: .entityId)
        try container.encode(sourceSurface, forKey: .sourceSurface)
        try container.encode(promoteAll, forKey: .promoteAll)
        try container.encodeIfPresent(composerEntry, forKey: .composerEntry)
        try container.encodeIfPresent(ref, forKey: .ref)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(sourceTitle, forKey: .sourceTitle)
        try container.encodeIfPresent(pageSection?.rawValue, forKey: .pageSection)
        try revisit.encode(to: encoder)
    }

    /// Section list root (no deep id).
    static func sectionRoot(_ section: WorkspaceSection) -> WorkspaceLocation {
        WorkspaceLocation(section: section)
    }

    /// One Person's page (S9-09 stub; the page itself is S9-16).
    static func personDetail(
        entityId: String,
        ref: String,
        title: String?,
        pageSection: ConclusionPageSection? = nil
    ) -> WorkspaceLocation {
        WorkspaceLocation(section: .persons, entityId: entityId, pageSection: pageSection, ref: ref, title: title)
    }

    /// One Event's page (S9-23 stub; the page itself is S9-24).
    static func eventDetail(entityId: String, ref: String, title: String?) -> WorkspaceLocation {
        WorkspaceLocation(section: .events, entityId: entityId, ref: ref, title: title)
    }

    /// One Place's page (S9-27).
    static func placeDetail(entityId: String, ref: String, title: String?) -> WorkspaceLocation {
        WorkspaceLocation(section: .places, entityId: entityId, ref: ref, title: title)
    }

    /// One Organization's page (S17-08).
    static func organizationDetail(entityId: String, ref: String, title: String?) -> WorkspaceLocation {
        WorkspaceLocation(section: .organizations, entityId: entityId, ref: ref, title: title)
    }

    /// One Source's page.
    static func sourcePage(sourceId: String, ref: String? = nil, title: String? = nil) -> WorkspaceLocation {
        WorkspaceLocation(section: .sources, sourceId: sourceId, sourceSurface: .page, ref: ref, title: title)
    }

    /// One Source type's page.
    static func sourceTypePage(typeId: String, title: String? = nil) -> WorkspaceLocation {
        WorkspaceLocation(section: .sourceTypes, typeId: typeId, title: title)
    }

    /// An Evidence graph's canvas.
    static func evidenceGraph(
        sourceId: String,
        graphId: String,
        subjectId: String? = nil,
        ref: String? = nil,
        title: String? = nil,
        sourceTitle: String? = nil
    ) -> WorkspaceLocation {
        WorkspaceLocation(
            section: .sources,
            sourceId: sourceId,
            graphId: graphId,
            subjectId: subjectId,
            sourceSurface: .graph,
            ref: ref,
            title: title,
            sourceTitle: sourceTitle
        )
    }

    /// The citation composer on the Citation of a reconciler record, its
    /// Observation in focus unless `focusingObservation` is false. Back
    /// returns to the page that opened it.
    static func composer(
        for outcome: CatalogReconcilerOutcome,
        focusingObservation: Bool = true
    ) -> WorkspaceLocation {
        .citationComposer(
            sourceId: outcome.sourceID,
            graphId: outcome.graphID,
            subjectId: outcome.subjectID,
            citationId: outcome.citationID,
            artifactId: outcome.artifactID,
            observationId: focusingObservation ? outcome.observationID : nil,
            ref: outcome.subjectRef,
            sourceTitle: outcome.sourceTitle
        )
    }

    /// Where a link of a provenance record leads: the Source page, the
    /// Citation with no Observation in focus, or the Citation with its
    /// Observation in focus.
    static func provenance(_ record: PVProvenanceSheetContent.Record, _ link: PVProvenanceLink) -> WorkspaceLocation {
        let outcome = record.outcome
        switch link {
        case .source: return .sourcePage(sourceId: outcome.sourceID, ref: nil, title: outcome.sourceTitle)
        case .citation: return .composer(for: outcome, focusingObservation: false)
        case .observation: return .composer(for: outcome)
        }
    }

    /// The citation composer on an Evidence graph.
    static func citationComposer(
        sourceId: String,
        graphId: String,
        subjectId: String? = nil,
        citationId: String? = nil,
        artifactId: String? = nil,
        observationId: String? = nil,
        connectFromSubjectId: String? = nil,
        connectToSubjectId: String? = nil,
        connectBridgeTypeKey: String? = nil,
        composerEntry: CitationComposerEntryKind? = nil,
        ref: String? = nil,
        title: String? = nil,
        sourceTitle: String? = nil
    ) -> WorkspaceLocation {
        WorkspaceLocation(
            section: .sources,
            sourceId: sourceId,
            graphId: graphId,
            subjectId: subjectId,
            citationId: citationId,
            artifactId: artifactId,
            observationId: observationId,
            connectFromSubjectId: connectFromSubjectId,
            connectToSubjectId: connectToSubjectId,
            connectBridgeTypeKey: connectBridgeTypeKey,
            composerEntry: composerEntry,
            sourceSurface: .citationComposer,
            ref: ref,
            title: title,
            sourceTitle: sourceTitle
        )
    }

    /// The Sources, Source types, People, Events, Places, or Organizations list. Detail places are not lists.
    var isListRoot: Bool {
        switch section {
        case .sources:
            return sourceId == nil
        case .sourceTypes:
            return typeId == nil
        case .metadata, .properties:
            return false
        case .persons, .events, .places, .organizations:
            return entityId == nil
        }
    }

    /// Same place, with the list's selected row replaced. Nil selects nothing.
    /// Identity is unchanged, so `go(to:)` coalesces instead of pushing.
    func withListSelection(_ selection: String?) -> WorkspaceLocation {
        var copy = self
        copy.revisit.listSelection = Self.nilIfEmpty(selection)
        return copy
    }

    /// This location once the composer shows Citation `id`: "" or nil is no Citation, an equal one
    /// leaves the location as it is, and a changed one clears the Observation the location focused.
    func followingCitation(_ id: String?) -> WorkspaceLocation {
        let value = Self.nilIfEmpty(id)
        guard citationId != value else { return self }
        var copy = self
        copy.citationId = value
        copy.observationId = nil
        return copy
    }

    /// Same record, on another section of its page. Nil, an unoffered section, or the
    /// first section the kind offers is stored as nil. `ref`, `title` and `sourceTitle` are kept.
    /// A push strips the revisit, so a new section opens at its top.
    func withPageSection(_ pageSection: ConclusionPageSection?) -> WorkspaceLocation {
        var copy = self
        copy.pageSection = Self.normalizedPageSection(pageSection, section: section, entityId: entityId)
        return copy
    }

    /// The same page, whichever row it has selected: a Metadata field or a Properties property is a place
    /// of its own, but selecting one stays on the page. A Properties category is another page.
    func isSamePage(as other: WorkspaceLocation) -> Bool {
        var (page, otherPage) = (self, other)
        for path in [\WorkspaceLocation.fieldId, \.propertyId] {
            page[keyPath: path] = nil
            otherPage[keyPath: path] = nil
        }
        return page == otherPage
    }

    /// Identity used for coalesce / equality of navigation — deep ids only.
    /// `ref`, `title`, `sourceTitle` and `revisit` are not identity; `pageSection` is.
    static func == (lhs: WorkspaceLocation, rhs: WorkspaceLocation) -> Bool {
        lhs.section == rhs.section
            && lhs.sourceId == rhs.sourceId
            && lhs.graphId == rhs.graphId
            && lhs.fieldId == rhs.fieldId
            && lhs.typeId == rhs.typeId
            && lhs.subjectId == rhs.subjectId
            && lhs.citationId == rhs.citationId
            && lhs.artifactId == rhs.artifactId
            && lhs.observationId == rhs.observationId
            && lhs.connectFromSubjectId == rhs.connectFromSubjectId
            && lhs.connectToSubjectId == rhs.connectToSubjectId
            && lhs.connectBridgeTypeKey == rhs.connectBridgeTypeKey
            && lhs.subjectTypeKey == rhs.subjectTypeKey
            && lhs.propertyId == rhs.propertyId
            && lhs.entityId == rhs.entityId
            && lhs.pageSection == rhs.pageSection
            && lhs.sourceSurface == rhs.sourceSurface
            && lhs.promoteAll == rhs.promoteAll
            && lhs.composerEntry == rhs.composerEntry
    }

    /// The Evidence graph this location is on (its canvas, its Citation composer
    /// or its Promote page), else nil.
    var graphSurfaceID: String? {
        switch sourceSurface {
        case .graph, .citationComposer, .promote: graphId
        default: nil
        }
    }

    /// Pending Connect handoff: endpoints are known, the bridge is not written yet.
    var isConnectPrefill: Bool {
        sourceSurface == .citationComposer
            && subjectId == nil
            && connectFromSubjectId != nil
            && connectToSubjectId != nil
            && connectBridgeTypeKey != nil
    }

    /// A graph, citationComposer or promote surface needs its graph; without
    /// one the location is the Source page, as a history entry with no
    /// `sourceSurface` decodes. Every way a location is built goes through this.
    private static func normalizedSurface(_ surface: SourceSurface, graphId: String?) -> SourceSurface {
        switch surface {
        case .graph, .citationComposer, .promote:
            return graphId == nil ? .page : surface
        case .page:
            return .page
        }
    }

    /// A section needs a record page that offers it, and the first section the kind
    /// offers is nil. Every way a location is built or changed goes through this.
    private static func normalizedPageSection(
        _ pageSection: ConclusionPageSection?,
        section: WorkspaceSection,
        entityId: String?
    ) -> ConclusionPageSection? {
        guard entityId != nil, let pageSection else { return nil }
        let offered = ConclusionPageSection.offered(by: section)
        guard offered.contains(pageSection), pageSection != offered.first else { return nil }
        return pageSection
    }

    private static func nilIfEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }
}

extension WorkspaceLocation {
    /// This location with its Source corrected to the Source `graph` is on now: a graph, citation
    /// composer or Promote entry made before the graph moved to another Source still names the old
    /// one. Nil when there is nothing to correct: no graph in the location, `graph` is nil or
    /// another graph (its row is not cached yet), or the Source already matches. The Source title
    /// cache is cleared, as it named the old Source.
    func correctingGraphSource(_ graph: CatalogEvidenceGraph?) -> WorkspaceLocation? {
        guard let graphId, let graph, graph.id == graphId, graph.sourceID != sourceId else { return nil }
        var corrected = self
        corrected.sourceId = graph.sourceID
        corrected.sourceTitle = nil
        return corrected
    }
}
