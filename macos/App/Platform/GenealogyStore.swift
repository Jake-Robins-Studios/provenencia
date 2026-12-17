import Foundation

struct InstallIdentity: Sendable, Equatable {
    var userID: String
    var displayName: String
    var ref: String
}

struct ProjectInfo: Sendable, Equatable {
    var label: String
    var folderName: String
    var createdAt: String
    var updatedAt: String
    var updatedByUserID: String
    var updatedByDisplayName: String
    var updatedByRef: String
    /// Durable catalog project identity (UUIDv7 string). Empty only if absent.
    var uuid: String = ""
}

struct OnboardingResult: Sendable, Equatable {
    var projectDir: String
    var userID: String
    var displayName: String
    var ref: String
    var project: ProjectInfo
}

struct CatalogSource: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var sourceTypeID: String
    var title: String
    var description: String
    /// Thumbnail JPEG under `objects/…` when cover is a pinned raster Artifact.
    var thumbnailRelPath: String = ""
    /// Unused on Source (file-type glyphs stay on Artifact rows). Kept for wire compat.
    var thumbnailMediaType: String = ""
    var thumbnailOriginalFilename: String = ""
    /// `artifact` (pinned raster primary) or `type_icon`.
    var coverMode: String = "type_icon"
    /// Set when `coverMode` is `artifact`.
    var primaryArtifactID: String = ""
    /// True when this Source has at least one Artifact (fileless counts).
    /// Used by the Sources list Evidence graph gate — not cover presence.
    var hasArtifact: Bool = false
    /// The Source's own date (when the record was made or first published); nil when undated.
    var date: CatalogDateValueInput?
    /// Where `date` falls in date order, from the engine; nil when undated or when the date is a phrase only.
    var dateSortKey: Int64? = nil
    /// False when the researcher marked the Source Private. Stored and read back; nothing else acts on it.
    var isPublic: Bool = true
    /// Latest audit revision of any work scoped to this Source (its row, notes,
    /// metadata, artifacts, Evidence graph) and when it was recorded. Sources
    /// list "Updated" sort reads the revision; zero means unset / unknown.
    var updated = CatalogActivity()
    /// When the Source was made (RFC3339 UTC, from its create audit transaction); empty when unknown.
    var createdAt: String = ""
    /// The mark the engine settled for `date`; nil is no mark. The date dialog and the Add and Copy sheets edit it (`SourceDateMarks`).
    var dateMark: CatalogValueMark? = nil
    /// The date as a citation prints it when it has a mark ("n.d.", "[12 March 1880]"), from the engine;
    /// empty for no mark.
    var dateDisplayText: String = ""
}

/// A value's mark beside its text (the wire `ValueMark`): the record does not give it, or it was
/// taken from elsewhere. Held as `CatalogValueMark?`; nil is no mark. Swift never settles a mark:
/// it holds what the engine sent and sends it back.
enum CatalogValueMark: Sendable, Equatable {
    case unknown
    case supplied
}

struct CatalogSourceNote: Sendable, Equatable, Identifiable {
    var id: String
    var sourceID: String
    var body: String
    /// Create attribution from audit (not a domain column).
    var authorDisplayName: String
    /// RFC3339 UTC create time from audit.
    var createdAt: String
}

struct CatalogFileRef: Sendable, Equatable {
    var id: String
    var relPath: String
    var originalFilename: String
    var mediaType: String
    var byteSize: Int64
    /// The type identifiers a stored image may sniff as, from Go's stored-type table. Empty for a non-image.
    var typeIdentifiers: [String] = []
}

struct CatalogArtifact: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var sourceID: String
    var fileID: String
    var label: String
    var description: String
    var file: CatalogFileRef?
    /// Thumbnail JPEG under `objects/…` (empty when fileless / non-image / skipped).
    var thumbnailRelPath: String = ""

    /// The trimmed stored path when this Artifact has a file the system can open:
    /// a file, a non-empty `fileID`, and a non-empty trimmed `relPath`.
    var openableRelPath: String? {
        guard let file, !fileID.isEmpty else { return nil }
        let trimmed = file.relPath.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// One Evidence graph: a named set of a Source's Artifacts.
struct CatalogEvidenceGraph: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var sourceID: String
    var name: String
    var description: String
    var artifactIDs: [String]
}

extension CatalogEvidenceGraph {
    /// The graph links at least one Artifact.
    var hasArtifact: Bool { !artifactIDs.isEmpty }

    /// The graph links this Artifact.
    func links(_ artifactID: String) -> Bool { artifactIDs.contains(artifactID) }

    /// `artifacts` filtered to the ones this graph links, in the order given
    /// (the Source page's Artifact order, not the link order).
    func linkedArtifacts(_ artifacts: [CatalogArtifact]) -> [CatalogArtifact] {
        let linked = Set(artifactIDs)
        return artifacts.filter { linked.contains($0.id) }
    }
}

/// One (graph, Artifact) link.
struct CatalogEvidenceGraphArtifactPair: Sendable, Equatable {
    var graphID: String
    var artifactID: String
}

/// A pair whose unlink the engine refuses, with why and, for `.artifactInUse`,
/// how many of the graph's Citations are on the Artifact (0 for `.lastArtifact`).
struct CatalogEvidenceGraphUnlinkBlock: Sendable, Equatable {
    var graphID: String
    var artifactID: String
    var reason: EvidenceGraphUnlinkReason
    var citationCount: Int
}

/// What a Move starts from: one Artifact or one Evidence graph. The wire takes
/// exactly one of the two ids; this enum cannot hold both.
enum CatalogSourceMoveSeed: Sendable, Equatable {
    case artifact(String)
    case graph(String)

    var id: String {
        switch self {
        case .artifact(let id), .graph(let id): id
        }
    }
}

/// What moving a seed's bundle to another Source would move and leave, read by
/// `getSourceMoveImpact`. The credibility labels are the engine's: "" is not
/// assessed (and "" for all three when no target was given).
struct CatalogSourceMoveImpact: Sendable, Equatable {
    var sourceID: String
    var artifacts: [CatalogArtifact]
    var graphs: [CatalogEvidenceGraph]
    var progress: [EvidenceGraphProgress]
    var sourceCredibilityLabel: String
    var targetCredibilityLabel: String
    var weighedAsLabel: String
    var credibilityDiffers: Bool
    var leavesSourceEmpty: Bool
    var leavesNoGraph: Bool
}

/// What `moveToSource` moved. `defaultGraphID` is the new Default graph the old
/// Source got when every graph moved.
struct CatalogSourceMoveResult: Sendable, Equatable {
    var artifactIDs: [String]
    var graphIDs: [String]
    var defaultGraphID: String?
    var effects: CatalogWriteEffects
}

extension CatalogArtifact {
    /// The trimmed label, else the ref: the one name every list and dialog shows.
    var displayTitle: String {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? ref : trimmed
    }

    /// The stored original name, else the stored path's last component, else the
    /// Artifact ref: the one name every surface gives an Artifact's file.
    static func fileDisplayName(originalFilename: String, relPath: String, ref: String) -> String {
        let trimmed = originalFilename.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let last = relPath.split(separator: "/").last, !last.isEmpty {
            return String(last)
        }
        return ref
    }

    /// `fileDisplayName` for this Artifact's own file (the ref when it has none).
    var fileDisplayName: String {
        Self.fileDisplayName(
            originalFilename: file?.originalFilename ?? "",
            relPath: file?.relPath ?? "",
            ref: ref
        )
    }

    /// True when the label is non-empty after trimming (`displayTitle` is the label, not the ref).
    var hasDisplayLabel: Bool {
        !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// True when the Artifact has a file row and a file id.
    var hasFile: Bool {
        file != nil && !fileID.isEmpty
    }

    /// True when the engine would take a first file for this Artifact: it has no file id. The one
    /// client read of that rule; a damaged row (an id with no file row) is not offered a file.
    var takesFirstFile: Bool {
        fileID.isEmpty
    }

    /// The Source type icon to show in place of a thumbnail: nil when the Artifact has a file.
    func thumbnailTypeIconKey(sourceTypeIconKey: String?) -> String? {
        hasFile ? nil : sourceTypeIconKey
    }
}

extension CatalogSource {
    /// The cover Artifact's id when the cover is a pinned Artifact. Nil otherwise.
    var coverArtifactID: String? {
        guard coverMode == "artifact", !primaryArtifactID.isEmpty else { return nil }
        return primaryArtifactID
    }
}

struct CatalogCredibilityGrade: Sendable, Equatable, Identifiable {
    var id: String
    var key: String
    var origin: String
    var label: String
    var sortOrder: Int
}

enum CatalogDeleteImpactGate: String, Sendable, Equatable, CaseIterable {
    case ok
    case inbound
    case notFound = "not_found"
    case edgeLocked = "edge_locked"
    case infra
    case originLocked = "origin_locked"
    case lastGraph = "last_graph"
}

/// The kinds the app asks GetDeleteImpact about and deletes through the DeleteImpact sheet. The
/// raw values are the engine's delete-impact kinds, pinned by `swift_vocabulary_test.go`.
enum DeleteImpactKind: String, Sendable, CaseIterable {
    case subject = "subject"
    case citation = "citation"
    case observation = "observation"
    case property = "property"
    case source = "source"
    case artifact = "artifact"
    case evidenceGraph = "evidence_graph"
    case sourceType = "source_type"
    case metadataField = "metadata_field"
}

struct CatalogDeleteImpact: Sendable, Equatable {
    var allowed: Bool
    var gate: CatalogDeleteImpactGate
    var groups: [CatalogDeleteImpactGroup]
    /// Non-blocking: rows that go with the target on erase (a Subject's handle membership).
    var cascades: [CatalogDeleteImpactGroup] = []
}

/// What `getUnpromoteImpact` reports: the handles an Unpromote deletes and the
/// bridge Subjects whose accepted claims it takes back, in bridge Subject id order.
struct CatalogUnpromoteImpact: Sendable, Equatable {
    var deletes: CatalogDeleteImpactGroup?
    var unpromotedBridgeSubjectIDs: [String]
}

struct CatalogDeleteImpactGroup: Sendable, Equatable {
    var via: String
    var kind: String
    var total: Int
    var listed: [CatalogDeleteImpactListed]
}

struct CatalogDeleteImpactListed: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var title: String
    var location: WorkspaceLocation
    /// The summary of a listed handle of a primary kind, which titles it; nil for any other row.
    var summary: CatalogConclusionSummary? = nil
}

/// One omnibar / SearchCatalog hit. `kind` is the wire string; `searchKind` types it.
struct CatalogSearchHit: Sendable, Equatable, Identifiable {
    var kind: String
    var id: String
    var ref: String
    var title: String
    var subtitle: String
    /// Stable match field code from Go (`title`, `notes`, …) — not UI copy.
    var matchReason: String
    /// Optional raw snippet for body/rollup matches; Mac localizes the prefix.
    var matchSnippet: String = ""
    var location: WorkspaceLocation
    /// Source cover raster path when already derived; empty otherwise.
    var thumbnailRelPath: String = ""
    /// Source-type icon key (type hits and Source type fallback).
    var iconKey: String = ""
    /// Accepted members, for primary-kind hits.
    var memberCount: Int = 0
    /// The list summary for a primary-kind hit. Title stays match text.
    var summary: CatalogConclusionSummary? = nil
}

struct CatalogSubjectType: Sendable, Equatable, Identifiable {
    var id: String
    var key: String
    var origin: String
    var label: String
    var description: String
    var refPrefix: String
    var candidateRefPrefix: String
}

struct CatalogSubject: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var sourceID: String
    var subjectTypeID: String
    var label: String
    var description: String

    /// The label without surrounding whitespace; nil when it is blank.
    var trimmedLabel: String? {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// A Conclusion handle (PER-…, EVT-…, PLC-…).
struct CatalogCanonicalEntity: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var subjectTypeID: String
    var label: String
}

/// Promotes one Subject onto one handle; accepted claims are members.
struct CatalogIdentityClaim: Sendable, Equatable, Identifiable {
    var id: String
    var subjectID: String
    var entityID: String
    var status: String
}

/// A view of one Subject's **accepted Identity Claim**: the claim and the handle
/// it promotes the Subject onto. "Membership" is the data model's word for that
/// relation (§6); it is never stored on its own, and provisional / rejected
/// claims are not memberships. `kind` is the handle's subject type key
/// (person, event, place, …). Unpromoted Subjects have none.
struct CatalogSubjectMembership: Sendable, Equatable {
    var subjectID: String
    var claimID: String
    var entity: CatalogCanonicalEntity
    var kind: String
    /// The handle's summary, which titles it; nil for a kind with no summary.
    var summary: CatalogConclusionSummary? = nil
    /// The handle's page, from the engine; nil for a kind with no page.
    var location: WorkspaceLocation? = nil
}

/// A row's target as the Promote page holds it, for a proposal or a Done: on `handleID` (target
/// handle), or off every handle (target new or skip, no handle).
struct CatalogPromoteGraphAlignmentFixed: Sendable, Equatable {
    var subjectID: String
    var handleID: String = ""
    var target: PromoteTargetCode = .handle
}

/// One row of a Done: the row's target as the page held it, and the research label the row names its
/// handle with (empty names none). Go trims the label.
struct CatalogPromoteBatchRow: Sendable, Equatable {
    var fixed: CatalogPromoteGraphAlignmentFixed
    var label: String = ""
}

/// A runner-up handle on a graph-alignment row.
struct CatalogPromoteGraphAlignmentAlternative: Sendable, Equatable {
    var handleID: String
    var handleRef: String
    var summary: CatalogConclusionSummary?
}

/// One Subject's proposal from `proposePromoteGraphAlignment` (S9-42).
struct CatalogPromoteGraphAlignmentRow: Sendable, Equatable, Identifiable {
    var subjectID: String
    var kind: String
    var target: PromoteTargetCode
    var handleID: String
    var handleRef: String
    var alternatives: [CatalogPromoteGraphAlignmentAlternative]
    var conflictWithFixed: Bool
    var possibleDuplicate: Bool
    /// With `possibleDuplicate`, the other row this one may be the same as.
    var duplicateOfSubjectID: String = ""
    /// The neighbor row this one was reached from; empty when it was not.
    var viaNeighborSubjectID: String = ""
    /// With `viaNeighborSubjectID`, the bridge Subject that records the link that nominated this row; empty for a link only implied.
    var viaBridgeSubjectID: String = ""
    /// A move reason when settling released an earlier pair of this row in this proposal; nil otherwise.
    var moveReason: PromoteMoveReason? = nil
    var moveNeighborSubjectID: String = ""
    var summary: CatalogConclusionSummary?
    /// True when a record minted for this Subject would be titled by its ref, so Promote offers a
    /// research label on New. False for an anchor.
    var newTitledByRef: Bool = false
    /// The handles among `handleID` and the alternatives that have no name or label and that this
    /// Subject would not name, so a research label is offered when it joins one.
    var titledByRefHandleIDs: Set<String> = []

    var id: String { subjectID }
}

/// What Done will do with one unfiled connection, as Go decided it.
struct CatalogPromoteGraphAlignmentConnection: Sendable, Equatable {
    var bridgeSubjectID: String
    var outcome: PromoteConnectionOutcome
    /// The Subject a skipped, unset or not-on-page outcome waits for; empty otherwise.
    var waitingSubjectID: String = ""
}

/// A proposal plus the audit revision it was read at. Done sends the revision back.
struct CatalogPromoteGraphAlignmentProposal: Sendable, Equatable {
    var revision: Int64
    var rows: [CatalogPromoteGraphAlignmentRow]
    /// Each unfiled connection's outcome. A connection Go leaves out (already filed) is not here.
    var connections: [CatalogPromoteGraphAlignmentConnection] = []
}

struct CatalogSubjectPosition: Sendable, Equatable {
    var subjectID: String
    var gridX: Int64
    var gridY: Int64
}

struct CatalogCitation: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var artifactID: String
    var locatorJSON: String
    var transcription: String
    var description: String
    var transcriptionUncertain: Bool
    var transcriptionNote: String
}

/// Citation list row for the composer identity menu (ref + transcription + count).
struct CatalogListedCitation: Sendable, Equatable, Identifiable {
    var citation: CatalogCitation
    var observationCount: Int
    /// Person labels this citation names, earliest observation first.
    var subjectNames: [String] = []
    /// The Citation's metadata board: its own values and what it inherits.
    var metadata: [CatalogMetadataEntry] = []
    /// The Citation's own Page value as a citation prints it; "" when it has none.
    var pageLabel: String = ""
    var id: String { citation.id }
}

/// One ordered NameValue part as stored on an Observation.
struct CatalogNameValuePart: Sendable, Equatable {
    var value: String
    var type: String
}

/// A depiction to save: the region locator and the absolute path of the image
/// the app rendered from it. Go stages the file; its bytes never cross the FFI.
struct CatalogDepictionValueInput: Sendable, Equatable {
    var regionJSON: String
    var imagePath: String
}

/// A saved depiction: its region locator and the `objects/…` path (relative to
/// the project folder) of the image Go stored. Either is empty when the stored
/// half is not one Go would show.
struct CatalogDepictionValue: Sendable, Equatable {
    var regionJSON: String
    var imageRelPath: String
}

/// A structured NameValue: the full-form reading plus optional ordered parts.
struct CatalogNameValue: Sendable, Equatable {
    var form: String
    var parts: [CatalogNameValuePart] = []
}

/// Where a Conclusion handle's title comes from, as the engine chose it
/// (`core/conclusiontitle`). `ConclusionSummaryDisplay` draws it; nothing else
/// chooses. A summary the engine sent no source for reads as `.ref`.
enum CatalogTitleSource: Sendable, Equatable {
    /// The kind's name: a person's name, a place's toponym, an Event's matrix title.
    case name
    /// The handle's working label.
    case label
    /// The handle's ref.
    case ref
}

/// One Place reached from a birth, death, or event. `names` are kept toponyms
/// in rank order. `parents` is the hierarchical chain at the walk's date.
struct CatalogChainedPlace: Sendable, Equatable {
    /// The Place; a Person page's place rows carry the event–place link's
    /// records in `CatalogConclusionDetail.derivedRows`.
    var entity: CatalogCanonicalEntity
    var names: [String] = []
    var parents: [String] = []
    /// True when several parents hold at once (join with "or").
    var parentsAreCandidates: Bool = false
    var titleSource: CatalogTitleSource = .ref
}

/// One related Place on a Place detail (S9-40).
struct CatalogPlaceRelationship: Sendable, Equatable, Identifiable {
    var entity: CatalogCanonicalEntity
    var title: String
    /// `part_of`, `contains`, `predecessor`, or `successor`.
    var kind: String
    /// The membership span (`part_of`, `contains`) or the other place's period (succession).
    var dating = CatalogDating()

    var id: String { "\(kind)-\(entity.id)" }
}

/// A birth or a death composed from the canonical graph.
struct CatalogLifeFacts: Sendable, Equatable {
    /// The birth or death event read; `nil` when none is linked. A Person page
    /// reads its date's records from `CatalogConclusionDetail.derivedRows`.
    var event: CatalogCanonicalEntity?
    /// Surviving birth (or death) events; above 1 is a disagreement, and
    /// `event` is the earliest dated one.
    var eventCount: Int = 0
    var date: CatalogDateValueInput?
    var dateCount: Int = 0
    var places: [CatalogChainedPlace] = []
}

/// One term-valued Property of a summary: the rank-1 displayed term, how many
/// values are displayed (above 1 is a disagreement), and the Property's label.
struct CatalogTermFacts: Sendable, Equatable {
    /// Always `.term` or nil; built by `GoStore.mapConclusionTerm`.
    var term: CatalogConclusionValue?
    var count = 0
    var propertyLabel = ""
}

/// One subject-role person on an event.
struct CatalogEventSubject: Sendable, Equatable {
    var entity: CatalogCanonicalEntity
    var name: CatalogNameValue?
    var nameValueCount: Int = 0
}

/// A row's place in its list, as Go sorts it (`conclusionsummaries.ListKey`, S16-26): rows with
/// `last` false first, then `primary` bytewise, then `ref` bytewise. Only the list reads fill it;
/// the app compares keys and never computes one.
struct CatalogListKey: Sendable, Equatable, Comparable {
    var last = false
    var primary = Data()
    var ref = ""

    /// Bytewise on `ref`, as `<` is: Swift's `String ==` treats canonically equivalent refs as equal.
    static func == (a: Self, b: Self) -> Bool {
        a.last == b.last && a.primary == b.primary && a.ref.utf8.elementsEqual(b.ref.utf8)
    }

    static func < (a: Self, b: Self) -> Bool {
        if a.last != b.last { return !a.last }
        if a.primary != b.primary { return a.primary.lexicographicallyPrecedes(b.primary) }
        return a.ref.utf8.lexicographicallyPrecedes(b.ref.utf8)
    }
}

/// One Person as a row, composed by Go from the auto-reconciler cache (S9-07).
/// Structures only; `PersonTitleDisplay` formats the title. Birth and death
/// are read by `PersonLifeDisplay`.
struct CatalogPersonSummary: Sendable, Equatable, Identifiable {
    var entity: CatalogCanonicalEntity
    /// Displayed auto-reconciled name; `nil` when no member names the Person.
    var name: CatalogNameValue?
    /// Displayed name values (names are one structure, so at most 1).
    var nameValueCount: Int
    var titleSource: CatalogTitleSource = .ref
    var birth: CatalogLifeFacts = CatalogLifeFacts()
    var death: CatalogLifeFacts = CatalogLifeFacts()
    /// The displayed gender and sex at birth terms; `PVGenderTreatment` chooses the colors.
    var gender = CatalogTermFacts()
    var sexAtBirth = CatalogTermFacts()
    /// The last revision that touched this Person and when; revision 0 when unknown.
    var updated = CatalogActivity()
    /// The `objects/…` path of the picture the Person leads with; "" when none.
    /// Filled by the Person list, the detail reads, and omnibar search hits.
    var pictureImageRelPath: String = ""
    /// The key the row's list sorts by; filled by `listConclusionSummaries` only.
    var listKey = CatalogListKey()

    var id: String { entity.id }
}

/// One Event as a row, composed by Go from the auto-reconciler cache (S9-22).
/// Structures only; `EventTitleDisplay` formats the title and
/// `DateRowDisplay.line(dating:)` the date line from `dating`, which Go chose;
/// Swift never picks which date key dates an event.
struct CatalogEventSummary: Sendable, Equatable, Identifiable {
    var entity: CatalogCanonicalEntity
    var eventName: String = ""
    var eventNameCount: Int = 0
    var eventTypeKey: String = ""
    /// The type term's origin; `eventTypeKey` is the product's only when this is `CatalogOrigin.provenencia`.
    var eventTypeOrigin: String = ""
    var eventTypeLabel: String = ""
    var eventTypeCount: Int = 0
    /// The one dating Go reads from the event's date, start, end and as-ofs.
    var dating = CatalogDating()
    /// The Properties whose values stand behind `dating`, each with its role, in
    /// the order the Date row shows them. Go reads them from the dating table
    /// (`vocabkey.DatingKeysOf`); Swift never chooses which keys date an event.
    var datingProperties: [CatalogDatingProperty] = []
    /// Subject-role persons, then every location's kept names.
    var subjects: [CatalogEventSubject] = []
    var places: [CatalogChainedPlace] = []
    /// The naming-matrix rule Go chose, and its parts.
    var title: CatalogEventTitle
    /// Derived by Go from `title.rule`: label for the label rule, ref for the ref rule, else name.
    var titleSource: CatalogTitleSource = .ref
    /// The last revision that touched this Event and when; revision 0 when unknown.
    var updated = CatalogActivity()
    /// The `objects/…` path of the picture the Event leads with; "" when none.
    var pictureImageRelPath: String = ""
    /// The key the row's list sorts by; filled by `listConclusionSummaries` only.
    var listKey = CatalogListKey()

    var id: String { entity.id }
}

/// A dating of an Event, a membership or a Place as Go chose it (S16-42, S20-33): its kind, its earliest and latest
/// date (`high` is nil when the dating is one date) and whether the period
/// continues before `low` or after `high`. `DateRowDisplay.line(dating:)` formats it.
struct CatalogDating: Sendable, Equatable {
    enum Kind: Sendable, Equatable {
        case none
        case occurrence
        case span
        case asOf
    }

    var kind: Kind = .none
    var low: CatalogDateValueInput?
    var high: CatalogDateValueInput?
    var openLow = false
    var openHigh = false
}

/// One Property behind a dating: its key and the part it plays.
struct CatalogDatingProperty: Sendable, Equatable {
    enum Role: Sendable, Equatable {
        case occurrence
        case start
        case end
        case asOf
    }

    var key: String
    var role: Role
}

/// An Event Subject's title and dating on an Evidence graph, as Go read them
/// from the graph's Observations (wire `SourceEventTitle`).
struct CatalogSourceEventTitle: Sendable, Equatable {
    var title: CatalogEventTitle
    var dating = CatalogDating()
}

/// An Event's title as Go chose it (Spike 9 R4): which row of the naming
/// matrix applies, and the parts that row reads. Canonical summaries and
/// Evidence graph cards both carry one, so they can't disagree.
/// `EventTitleDisplay` fills the rule's L10n template; it does not choose.
struct CatalogEventTitle: Sendable, Equatable {
    enum Rule: Sendable, Equatable {
        case recordedName
        case one
        case couple
        case etAl
        case label
        case typeAtPlace
        case type
        case ref
    }

    var rule: Rule
    var recordedName: String = ""
    var label: String = ""
    var ref: String = ""
    var typeKey: String = ""
    /// The type term's origin; `typeKey` is the product's only when this is `CatalogOrigin.provenencia`.
    var typeOrigin: String = ""
    var typeLabel: String = ""
    /// The title's subjects in the order Go chose: the people when there are
    /// any, else the organizations.
    var subjects: [Subject] = []
    var place: String = ""

    /// One subject of the title: a person (its name; none reads "unnamed
    /// person") or an organization (its text).
    struct Subject: Sendable, Equatable {
        var name: CatalogNameValue? = nil
        var text: String = ""
    }
}

/// One Place as a row, composed by Go from the auto-reconciler cache (S9-25).
/// `names` are the kept toponyms in rank order. Period and parents come from
/// the Place chain composer; `kind` stays empty. `PlaceTitleDisplay` formats
/// the title.
struct CatalogPlaceSummary: Sendable, Equatable, Identifiable {
    var entity: CatalogCanonicalEntity
    var names: [String] = []
    /// The Place's period as Go read it from its start, end and as-of dates.
    var dating = CatalogDating()
    /// The Properties behind `dating`, in the order the Period row shows them.
    var datingProperties: [CatalogDatingProperty] = []
    var kind: String = ""
    var parents: [String] = []
    var parentsAreCandidates: Bool = false
    var titleSource: CatalogTitleSource = .ref
    var partOf: [CatalogPlaceRelationship] = []
    var contains: [CatalogPlaceRelationship] = []
    var predecessors: [CatalogPlaceRelationship] = []
    var successors: [CatalogPlaceRelationship] = []
    /// The last revision that touched this Place and when; revision 0 when unknown.
    var updated = CatalogActivity()
    /// The `objects/…` path of the picture the Place leads with; "" when none.
    var pictureImageRelPath: String = ""
    /// The key the row's list sorts by; filled by `listConclusionSummaries` only.
    var listKey = CatalogListKey()

    var id: String { entity.id }
}

/// One Organization as a row. `names` are the kept `organization_name` values in rank order;
/// `type` is the kept `organization_type`. `ConclusionSummaryDisplay` titles it and
/// `OrganizationTypeDisplay` words its type.
struct CatalogOrganizationSummary: Sendable, Equatable, Identifiable {
    var entity: CatalogCanonicalEntity
    var names: [String] = []
    var type = CatalogTermFacts()
    var titleSource: CatalogTitleSource = .ref
    /// The last revision that touched this Organization and when; revision 0 when unknown.
    var updated = CatalogActivity()
    /// The key the row's list sorts by; filled by `listConclusionSummaries` only.
    var listKey = CatalogListKey()

    var id: String { entity.id }
}

/// One Property value on a Conclusion detail: exactly one case per value type.
enum CatalogConclusionValue: Sendable, Equatable {
    case none
    case text(String)
    case integer(Int64)
    case boolean(Bool)
    /// `origin` is the term's: `key` names a product term only when `CatalogOrigin.isProduct(origin)`.
    case term(id: String, key: String, label: String, origin: String)
    case date(CatalogDateValueInput)
    case name(CatalogNameValue)
    /// A likeness: its stored crop; its region is sent on a gallery picture's record (empty when not readable), not on the evidence wire.
    case depiction(CatalogDepictionValue)

    /// A likeness, drawn as a crop rather than worded.
    var isDepiction: Bool {
        if case .depiction = self { return true }
        return false
    }

    /// A term's `key` when it is a product term, else nil (also nil for any other
    /// value): a researcher's own term may be keyed like one, so only the product's
    /// names a seeded term. The twin of `CatalogPropertyTerm.productKey`.
    var productKey: String? {
        guard case .term(_, let key, _, let origin) = self, CatalogOrigin.isProduct(origin) else { return nil }
        return key
    }
}

/// One auto-reconciled value of a Property (S9-14). `.kept` is displayed;
/// any other reason says why it isn't.
struct CatalogReconciledValue: Sendable, Equatable, Identifiable {
    var rank: Int
    var reason: ReconcilerReason
    /// Distinct Sources behind it.
    var support: Int
    /// Negative records that match it.
    var against: Int
    var value: CatalogConclusionValue
    /// On a provenance sheet's life row over Places: the distinct Sources behind
    /// it across every link to the same Place. 0 elsewhere.
    var pooledSupport: Int = 0

    var id: Int { rank }
    var isDisplayed: Bool { reason == .kept }
}

/// What the auto-reconciler did with one Observation, with the record's own
/// value and the evidence it weighed. Empty keys are the scale defaults
/// (standard credibility).
struct CatalogReconcilerOutcome: Sendable, Equatable, Identifiable {
    var observationID: String
    var observationRef: String
    var reason: ReconcilerReason
    /// The value it went into; nil for none.
    var valueRank: Int?
    /// The negative Observation that denied it; "" when not denied.
    var deniedByObservationID: String
    var recorded: CatalogConclusionValue
    var subjectID: String
    var subjectRef: String
    /// The Evidence graph of the Observation's Subject.
    var graphID: String = ""
    var citationID: String
    var artifactID: String = ""
    var sourceID: String
    var sourceTitle: String
    var credibilityKey: String
    var transcriptionUncertain: Bool
    /// Grade order relative to the default grade, as the auto-reconciler
    /// weighed it: below 0 is weak evidence.
    var credibilityOffset: Int = 0
    /// For "outvoted": the winning value's Sources of every Source that
    /// voted on that unit. 0 otherwise.
    var voteSupport: Int = 0
    var voteTotal: Int = 0
    /// The citation line's parts: the Artifact and Citation labels ("" for
    /// none) and the Citation locator's page (0, "" for none).
    var artifactLabel: String = ""
    var citationLabel: String = ""
    var artifactPage: Int = 0
    var pageLabel: String = ""
    /// The displayed value the record counts under: its value rank for a kept
    /// or folded record of a displayed value, else 0.
    var groupRank: Int = 0
    /// On a negative record: it eliminated a value in its field.
    var deniedAValue: Bool = false
    /// For a denied record: the Source title of the record that denied it; ""
    /// when that record is not in the field.
    var deniedBySourceTitle: String = ""

    var id: String { observationID }
    var isLowTrustSource: Bool { credibilityOffset < 0 }
}

/// How many records sit behind a field and how many Sources its row names;
/// the engine's `FieldRecordCounts`.
struct CatalogFieldRecordCounts: Sendable, Equatable {
    var records: Int = 0
    var sources: Int = 0
}

/// One Property of a handle's detail. Go computes `state`.
struct CatalogConclusionField: Sendable, Equatable, Identifiable {
    var propertyID: String
    var propertyKey: String
    var label: String
    var valueType: PropertyValueType
    var state: ReconciledState
    var values: [CatalogReconciledValue]
    /// Empty on a detail page's field; filled on a provenance sheet's read.
    var outcomes: [CatalogReconcilerOutcome]
    var recordCounts: CatalogFieldRecordCounts = .init()

    var id: String { propertyID }
    /// Whether any record sits behind the field.
    var hasRecords: Bool { recordCounts.records > 0 }
    var displayedValues: [CatalogReconciledValue] { values.filter(\.isDisplayed) }
}

/// One picture a handle's gallery shows: its image and the record (its
/// earliest Observation) the tile opens.
struct CatalogPicture: Sendable, Equatable, Identifiable {
    var imageRelPath: String
    var record: CatalogReconcilerOutcome
    /// True for the picture chosen as the handle's portrait or thumbnail
    /// (S10-39); at most one.
    var preferred: Bool = false
    /// True for the picture the header leads with: the preferred one,
    /// else the earliest; exactly one in a gallery.
    var leads: Bool = false
    /// The Artifact File the picture was cut from, when Go says the picture has a whole view
    /// (`depictionvalue.WholeView`); its region is `record.recorded`'s depiction. Nil: the crop only.
    var wholeFile: CatalogFileRef? = nil
    /// The 1-based file page of `wholeFile` to draw when it is a paged File (a PDF); 0 for a raster
    /// image or no whole file (`depictionvalue.WholeView`).
    var wholePage: Int = 0

    var id: String { record.observationID }
}

/// What a per-entity read was built from (S16-24), as the ids the app's write
/// effects name: the canonical handles and associations it read (its own
/// included), the Evidence graphs whose records it shows, and the Sources whose
/// words it shows. The session follows them (`CatalogQueryRefresh.followsInputs`).
struct CatalogPageInputs: Sendable, Equatable {
    var handles: Set<String> = []
    var evidenceGraphs: Set<String> = []
    var sources: Set<String> = []
}

/// A Person's accepted claims grouped by Source, and what the read was built from.
struct CatalogPersonClaims: Sendable, Equatable {
    var groups: [CatalogPersonClaimGroup] = []
    var inputs = CatalogPageInputs()
}

/// The accepted claims of one Person that come from one Source. The Source's
/// type is its id; the app resolves the label from the source types list.
struct CatalogPersonClaimGroup: Sendable, Equatable {
    var sourceID: String
    var sourceRef: String
    var title: String
    var sourceTypeID: String
    /// The Source's own date; nil when undated or marked unknown.
    var sourceDate: CatalogDateValueInput?
    var claims: [CatalogPersonClaim]
}

/// One accepted claim: the claimed Subject and its Observations, on the
/// Evidence graph that holds them. `graphRef` is empty for a graph with no ref.
struct CatalogPersonClaim: Sendable, Equatable {
    var claimID: String
    var graphID: String
    var graphRef: String
    var graphName: String
    var subject: CatalogSubject
    var observations: [CatalogObservation]
}

/// A Person's family (S13-04, S16-82), grouped by Go: the partner units (each
/// partner with the children they share) and the one-parent unit (the children
/// with no other known parent), in that order; the sibling groups (the person's
/// siblings by the parents they share, the person among them); and the couples
/// the page shows with their marriages. Canonical people only. Each unit's and
/// group's children are in birth order, undated last (S13-12).
struct CatalogPersonFamily: Sendable, Equatable {
    var units: [CatalogFamilyUnit]
    /// The person's own summary; nil when an engine did not send it.
    var person: CatalogPersonSummary? = nil
    /// The person's siblings by the parents they share with the person, the
    /// person among them; the first group is the person's.
    var siblingGroups: [CatalogSiblingGroup] = []
    /// Every couple the page shows with a marriage: the person and a partner, or
    /// two of the person's parents. `siblingGroups` and `units` name them by index.
    var couples: [CatalogFamilyCouple] = []
    var inputs = CatalogPageInputs()
}

/// One event of a Person's timeline (S13-05): an event the person took part in
/// directly, in any role. `roles` are the person's distinct role terms on it
/// (usually one; empty when the participation has none), `participants` the
/// other canonical people on it, the most important role first. `span` is where
/// its date sits on the line of years, nil for an event Go's order puts last;
/// Swift does not sort, group, title or place. `age` is the person's age on it
/// in whole years, worked out in Go; nil when it cannot be told.
struct CatalogPersonEvent: Sendable, Equatable, Identifiable {
    var event: CatalogEventSummary
    var roles: [CatalogConclusionValue]
    var participants: [CatalogEventParticipant]
    var span: CatalogTimelineSpan? = nil
    var age: CatalogAgeRange? = nil
    /// The person's organizations this row was reached through, in the order the
    /// Affiliations block lists them; empty on a row the person took part in
    /// themselves, which has `roles`.
    var via: [CatalogOrganizationSummary] = []

    var id: String { event.entity.id }

    /// "Dated" is "has a span": one fact, one field.
    var dated: Bool { span != nil }
}

/// Where a date sits on a line of years: `from` to `to`, a whole year being
/// [y, y+1). An open side (BEF, AFT, a range with one year) spans its known end
/// and is flagged.
struct CatalogTimelineSpan: Sendable, Equatable {
    var from: Double
    var to: Double
    var openStart: Bool
    var openEnd: Bool
}

/// A person's age on an event in whole years, `lo` to `hi`: equal when the
/// dates leave no doubt. An open side (a BEF or AFT birth or event) is flagged
/// and its bound is 0: only the other side is known.
struct CatalogAgeRange: Sendable, Equatable {
    var lo: Int
    var hi: Int
    var openLo = false
    var openHi = false
}

/// Where the timeline puts a birth or a death. `eventId` is the recorded event,
/// nil for a placeholder; `place` is the dated event a marker with no span of
/// its own sits after or before, nil for none. No date is invented.
struct CatalogLifeMarker: Sendable, Equatable {
    enum Place: Sendable, Equatable { case after(eventId: String), before(eventId: String) }

    var eventId: String? = nil
    var place: Place? = nil
}

/// A Person's timeline: the events in the Timeline's order (date order, with S16-02's moves) and the birth and death markers.
struct CatalogPersonTimeline: Sendable, Equatable {
    var events: [CatalogPersonEvent] = []
    var birth = CatalogLifeMarker()
    var death = CatalogLifeMarker()
    var inputs = CatalogPageInputs()
}

/// How heavily a record link weighs. Facts are not sent.
enum CatalogRecordLinkStrength: Sendable, Equatable {
    case weak
    case strong
}

/// One other person two records both name, by canonical entity id, and how
/// heavily the records agree about them.
struct CatalogRecordLink: Sendable, Equatable {
    var entityID: String
    var strength: CatalogRecordLinkStrength
}

/// One Evidence graph of a Person and its Source. `graphRef` is empty for a
/// graph with no ref.
struct CatalogRecordLinksGraph: Sendable, Equatable, Identifiable {
    var graphID: String
    var graphRef: String
    var graphName: String
    var sourceID: String
    var sourceTitle: String

    var id: String { graphID }
}

/// The lines between two graphs of a read, by graph id.
struct CatalogRecordLinksPair: Sendable, Equatable {
    var graphAID: String
    var graphBID: String
    var lines: [CatalogRecordLink]
}

/// How a Person's records connect: their Evidence graphs in the Sources
/// section's order, and for each pair of graphs that name another person in
/// common, a line for each (S13-27).
struct CatalogPersonRecordLinks: Sendable, Equatable {
    var graphs: [CatalogRecordLinksGraph] = []
    var pairs: [CatalogRecordLinksPair] = []
    /// The read passed its work bound and compared nothing: no pair is sent.
    var notCounted = false
    /// More lines were found than Go sends (`persondetail.maxRecordLinkLines`), strong lines first.
    var linesDropped = false
    var inputs = CatalogPageInputs()
}

/// One other canonical person on an event and their role terms.
struct CatalogEventParticipant: Sendable, Equatable {
    var person: CatalogPersonSummary
    var roles: [CatalogConclusionValue]
}

/// One family unit.
struct CatalogFamilyUnit: Sendable, Equatable {
    /// What a unit is to the person.
    enum Kind: Sendable, Equatable {
        /// `partners`: one partner; `children`: the person's children with them.
        case partner
        /// `children`: the person's children with no other known parent.
        case oneParent
    }

    var kind: Kind
    var partners: [CatalogFamilyMember]
    var children: [CatalogFamilyMember]
    /// For a `.partner` unit, the index in the family's `couples` of the couple
    /// of the person and the partner; empty when they have no marriage.
    var coupleIndexes: [Int] = []
}

/// The person's siblings who share exactly the same of the person's parents, the
/// person among them. `parents` are the person's parents the group shares, in
/// the person's parent order; `children` are in birth order, undated last, and
/// the person's own member has no link. `coupleIndexes` are indexes in the
/// family's `couples`: the couples among the group's parents.
struct CatalogSiblingGroup: Sendable, Equatable {
    var parents: [CatalogFamilyMember]
    var children: [CatalogFamilyMember]
    var coupleIndexes: [Int] = []
}

/// Two people the page shows together and the marriage events both are subjects
/// of, earliest first.
struct CatalogFamilyCouple: Sendable, Equatable {
    var aEntityId: String
    var bEntityId: String
    var marriages: [CatalogEventSummary]
}

/// One relative and the person's link to them. `link` is nil for a co-parent
/// known only through a child.
struct CatalogFamilyMember: Sendable, Equatable {
    var person: CatalogPersonSummary
    var link: CatalogFamilyLink?
}

/// What a link rests on: `recorded` when it is filed (not only implied),
/// `associationIDs` the relationship and participation entities behind it, and
/// `implied` the patterns that imply it.
struct CatalogFamilyLink: Sendable, Equatable {
    var recorded: Bool
    var associationIDs: [String]
    var implied: [CatalogKinshipShape]
}

/// One pattern that implies a link, through its pivot (the marriage or birth,
/// or the shared parent).
struct CatalogKinshipShape: Sendable, Equatable {
    enum Pattern: Sendable, Equatable {
        case marriageSpouses, birthParents, sharedParent, parentOfParent
    }

    var pattern: Pattern
    var pivotID: String
}

/// One handle's detail (S9-15), composed by Go from the auto-reconciler cache.
/// Generic over kind: Person, Event, Place and Organization pages all read it.
struct CatalogConclusionDetail: Sendable, Equatable {
    var entity: CatalogCanonicalEntity
    var fields: [CatalogConclusionField]
    /// Accepted members.
    var memberCount: Int = 0
    /// The handle's summary for its kind, read in the same call, so a page
    /// has one load, one error, and one consistent read.
    var summary: CatalogConclusionSummary?
    /// The handle's pictures, earliest recorded first.
    var pictures: [CatalogPicture] = []
    /// A Person's life rows: the records of each field a row reads off another
    /// handle, keyed by that handle (S13-06). Empty for every other kind.
    var derivedRows: [CatalogDerivedRow] = []
    /// A Person's organizations, one per organization, each with its Vitals block (S17-21). Empty for every other kind.
    var affiliations: [CatalogAffiliation] = []
    var inputs = CatalogPageInputs()
}

/// One organization a Person belongs to: the organization, the Vitals block its
/// row goes in and the person's memberships in it, in date order.
struct CatalogAffiliation: Sendable, Equatable {
    var organization: CatalogOrganizationSummary
    var block: CatalogAffiliationBlock
    var memberships: [CatalogAffiliationMembership]
}

/// One membership: its association handle, the person's role in it (nil when it
/// has none) and its dating (`.none` when undated).
struct CatalogAffiliationMembership: Sendable, Equatable {
    var association: CatalogCanonicalEntity
    var role: CatalogConclusionValue?
    var dating: CatalogDating
}

/// The Person page Vitals block an organization's row goes in. The case order is
/// the draw order: households above affiliations.
enum CatalogAffiliationBlock: String, Sendable, Equatable, CaseIterable {
    case households
    case affiliations
}

/// A Person life row whose value is read off other handles.
enum CatalogDerivedRowKind: String, Sendable, Equatable {
    case birthDate = "birth_date"
    case birthPlace = "birth_place"
    case deathDate = "death_date"
    case deathPlace = "death_place"
}

/// The field a derived row reads off the entity that owns it. `event` is the
/// owner's summary when the owner is an Event. `place` is the Place a place
/// row's owner (an event–place link) holds on its place end.
struct CatalogOwnerField: Sendable, Equatable {
    var entity: CatalogCanonicalEntity
    var event: CatalogEventSummary? = nil
    var place: CatalogChainedPlace? = nil
    var field: CatalogConclusionField
}

/// One life row's records, one owner per entity it reads, in Go's order.
struct CatalogDerivedRow: Sendable, Equatable {
    var kind: CatalogDerivedRowKind
    var owners: [CatalogOwnerField]
}

/// One handle's row for its kind, as the lists show it.
enum CatalogConclusionSummary: Sendable, Equatable, Identifiable {
    case person(CatalogPersonSummary)
    case event(CatalogEventSummary)
    case place(CatalogPlaceSummary)
    case organization(CatalogOrganizationSummary)
}

extension CatalogConclusionSummary {
    /// The handle's id.
    var id: String {
        switch self {
        case .person(let summary): summary.id
        case .event(let summary): summary.id
        case .place(let summary): summary.id
        case .organization(let summary): summary.id
        }
    }

    var person: CatalogPersonSummary? {
        if case .person(let summary) = self { summary } else { nil }
    }

    var event: CatalogEventSummary? {
        if case .event(let summary) = self { summary } else { nil }
    }

    var place: CatalogPlaceSummary? {
        if case .place(let summary) = self { summary } else { nil }
    }

    var organization: CatalogOrganizationSummary? {
        if case .organization(let summary) = self { summary } else { nil }
    }

    /// The `objects/…` path of the picture this summary leads with; "" when none.
    var pictureImageRelPath: String {
        switch self {
        case .person(let summary): summary.pictureImageRelPath
        case .event(let summary): summary.pictureImageRelPath
        case .place(let summary): summary.pictureImageRelPath
        case .organization: ""
        }
    }
}

/// One Observation row with Property summary (graph / card payloads).
struct CatalogObservation: Sendable, Equatable, Identifiable {
    var id: String
    var ref: String
    var citationID: String
    var subjectID: String
    var propertyID: String
    var polarity: String
    var valueText: String
    var valueInteger: Int64?
    var valueBoolean: Bool? = nil
    var valueDateID: String
    /// Structured DateValue when listed from the catalog (locale-aware display).
    var date: CatalogDateValueInput? = nil
    var valueNameID: String
    /// name_values.form when listed (denormalized into valueText as well).
    var nameForm: String = ""
    /// Ordered name_value_parts when listed (empty when form-only).
    var nameParts: [CatalogNameValuePart] = []
    var valueSubjectID: String
    var valueTermID: String
    var propertyKey: String
    var propertyLabel: String
    var propertyValueType: String
    /// Product/user term key when `valueTermID` is set (empty when unknown).
    var valueTermKey: String = ""
    /// The term's origin; its key is the product's only when this is `CatalogOrigin.provenencia`.
    var valueTermOrigin: String = ""
    /// depiction_values.id when the Observation holds a depiction.
    var valueDepictionID: String = ""
    /// The saved depiction when listed; response data, never sent back to Go.
    var depiction: CatalogDepictionValue? = nil
}

/// What Go says about one Property value type (`propertymeta.Types`).
struct CatalogPropertyValueTypeRule: Sendable, Equatable {
    var valueType: String
    var researcherCreatable: Bool
    /// A Property of this type cannot hold several values.
    var singleOnly: Bool
    /// An Observation of this type may be negative; a yes/no says No with its value.
    var negatable: Bool
}

struct CatalogProperty: Sendable, Equatable, Identifiable {
    var id: String
    var key: String
    var origin: String
    var label: String
    var description: String
    /// text | integer | date | name | subject | term | depiction
    var valueType: String
    /// single | multiple. Empty input is treated as single.
    var cardinality: String = PropertyCardinality.single.rawValue
}

struct CatalogPropertyTerm: Sendable, Equatable, Identifiable {
    var id: String
    var propertyID: String
    var key: String
    var origin: String
    var label: String
    var description: String

    /// `key` when this is a product term, else nil: a researcher's own term
    /// may be keyed like one, so only the product's names a seeded term.
    var productKey: String? { CatalogOrigin.isProduct(origin) ? key : nil }
}

struct CatalogSubjectTypeProperty: Sendable, Equatable, Identifiable {
    var property: CatalogProperty
    var sortOrder: Int
    var locked: Bool

    var id: String { property.id }
}

struct CatalogSubjectTypePresentation: Sendable, Equatable, Identifiable {
    var typeKey: String
    var l10nKey: String
    var iconSymbol: String
    var role: String
    var placeable: Bool
    var paletteSort: Int
    var requiresCitationAtCreate: Bool
    var label: String

    var id: String { typeKey }
}

struct CatalogGridCell: Sendable, Equatable {
    var gridX: Int64
    var gridY: Int64
}

extension Sequence where Element == CatalogSubjectPosition {
    /// Each Subject's cell by Subject id; the first row wins on a duplicate.
    var cellsBySubject: [String: CatalogGridCell] {
        Dictionary(
            map { ($0.subjectID, CatalogGridCell(gridX: $0.gridX, gridY: $0.gridY)) },
            uniquingKeysWith: { first, _ in first }
        )
    }
}

struct CatalogConnectEdge: Sendable, Equatable {
    var propertyKey: String
    var endpointTypeKey: String
}

struct CatalogConnectRule: Sendable, Equatable {
    var fromTypeKey: String
    var toTypeKey: String
    var bridgeTypeKey: String
    var edgePropertyKeys: [String]
    var disambiguation: String
    var refuse: Bool
    var edges: [CatalogConnectEdge] = []

    /// FakeStore and unit-test double of `connectrules` product bridges / `All()`.
    /// Live connect reads `listConnectRules` only. When the Go registry changes, update this table in the same change.
    static let productMatrix: [CatalogConnectRule] = [
        CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "event",
            bridgeTypeKey: "participation", edgePropertyKeys: ["person", "event"],
            disambiguation: SeededPropertyKey.role, refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "event", toTypeKey: "person",
            bridgeTypeKey: "participation", edgePropertyKeys: ["person", "event"],
            disambiguation: SeededPropertyKey.role, refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "person",
            bridgeTypeKey: "relationship", edgePropertyKeys: ["person", "related_to"],
            disambiguation: "relationship_type", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "related_to", endpointTypeKey: "person"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "event", toTypeKey: "place",
            bridgeTypeKey: "location", edgePropertyKeys: ["event", "place"],
            disambiguation: "none", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
                CatalogConnectEdge(propertyKey: "place", endpointTypeKey: "place"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "place", toTypeKey: "event",
            bridgeTypeKey: "location", edgePropertyKeys: ["event", "place"],
            disambiguation: "none", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
                CatalogConnectEdge(propertyKey: "place", endpointTypeKey: "place"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "place", toTypeKey: "place",
            bridgeTypeKey: "place_relationship", edgePropertyKeys: ["from", "to"],
            disambiguation: "place_relationship_type", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "from", endpointTypeKey: "place"),
                CatalogConnectEdge(propertyKey: "to", endpointTypeKey: "place"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "organization",
            bridgeTypeKey: "organization_membership", edgePropertyKeys: ["person", "organization"],
            disambiguation: SeededPropertyKey.membershipRole, refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "organization", endpointTypeKey: "organization"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "organization", toTypeKey: "person",
            bridgeTypeKey: "organization_membership", edgePropertyKeys: ["person", "organization"],
            disambiguation: SeededPropertyKey.membershipRole, refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "person", endpointTypeKey: "person"),
                CatalogConnectEdge(propertyKey: "organization", endpointTypeKey: "organization"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "organization", toTypeKey: "event",
            bridgeTypeKey: "organization_participation", edgePropertyKeys: ["organization", "event"],
            disambiguation: "none", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "organization", endpointTypeKey: "organization"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "event", toTypeKey: "organization",
            bridgeTypeKey: "organization_participation", edgePropertyKeys: ["organization", "event"],
            disambiguation: "none", refuse: false,
            edges: [
                CatalogConnectEdge(propertyKey: "organization", endpointTypeKey: "organization"),
                CatalogConnectEdge(propertyKey: "event", endpointTypeKey: "event"),
            ]
        ),
        CatalogConnectRule(
            fromTypeKey: "person", toTypeKey: "place",
            bridgeTypeKey: "", edgePropertyKeys: [], disambiguation: "", refuse: true
        ),
        CatalogConnectRule(
            fromTypeKey: "place", toTypeKey: "person",
            bridgeTypeKey: "", edgePropertyKeys: [], disambiguation: "", refuse: true
        ),
        CatalogConnectRule(
            fromTypeKey: "event", toTypeKey: "event",
            bridgeTypeKey: "", edgePropertyKeys: [], disambiguation: "", refuse: true
        ),
        CatalogConnectRule(
            fromTypeKey: "organization", toTypeKey: "place",
            bridgeTypeKey: "", edgePropertyKeys: [], disambiguation: "", refuse: true
        ),
        CatalogConnectRule(
            fromTypeKey: "place", toTypeKey: "organization",
            bridgeTypeKey: "", edgePropertyKeys: [], disambiguation: "", refuse: true
        ),
    ]

    /// The Property whose Observation carries the bridge's term (a role, a relationship type);
    /// nil when the rule has none (`disambiguation` is "none" or empty). The one reading of it.
    var termPropertyKey: String? {
        let key = disambiguation.trimmingCharacters(in: .whitespacesAndNewlines)
        return key.isEmpty || key == "none" ? nil : key
    }

    /// The Property keys the bridge's connect sentence reads: both edges and the term.
    /// A card shows every other Observation as an extra row.
    var sentencePropertyKeys: Set<String> {
        guard !refuse else { return [] }
        var keys = Set(edges.map(\.propertyKey))
        if let termPropertyKey { keys.insert(termPropertyKey) }
        return keys
    }

    /// The first rule that connects a bridge of this type; nil for a type no rule connects.
    static func bridge(_ typeKey: String, in rules: [CatalogConnectRule]) -> CatalogConnectRule? {
        rules.first { $0.bridgeTypeKey == typeKey && !$0.refuse }
    }

    static func match(from fromTypeKey: String, to toTypeKey: String, in rules: [CatalogConnectRule]) -> CatalogConnectRule {
        rules.first(where: { $0.fromTypeKey == fromTypeKey && $0.toTypeKey == toTypeKey })
            ?? CatalogConnectRule(
                fromTypeKey: fromTypeKey,
                toTypeKey: toTypeKey,
                bridgeTypeKey: "",
                edgePropertyKeys: [],
                disambiguation: "",
                refuse: true
            )
    }
}

struct CatalogCredibilityAssessment: Sendable, Equatable {
    var id: String
    var sourceID: String
    var gradeID: String
    var gradeKey: String
    var gradeLabel: String
    var argument: String
}

struct CatalogSourceType: Sendable, Equatable, Identifiable {
    var id: String
    var key: String
    var origin: String
    var label: String
    var description: String
    /// Closed design-system `type_*` key for evidence representation.
    var iconKey: String = PVMarkKey.defaultTypeMark.rawValue
    /// How many sources classify as this type. Deleting is only allowed at
    /// 0 — the engine refuses otherwise (`sourcetypes.in_use`). Only
    /// `listSourceTypes` and `updateSourceType` populate it.
    var usedBy: Int = 0
    /// How many metadata fields this type suggests, each once — the list's
    /// third column, so browsing never fetches every type's join rows. Only
    /// `listSourceTypes` and `updateSourceType` populate it.
    var suggestedFieldCount: Int = 0
    /// True when the type's stored list format is not blank, so a Source of it can
    /// copy its source-list entry. Every type read sets it.
    var hasListFormat: Bool = false
}

/// A Source type's three citation formats, each as the engine stores it with
/// its fields shown by key. Empty text is no format.
struct CatalogCitationFormats: Sendable, Equatable {
    var typeID: String
    var full: String
    var short: String
    var list: String
    /// For each key more than one field holds, the field it means (key to field
    /// id): what the engine read back, and what a save sends.
    var fieldChoices: [String: String] = [:]

    func text(_ form: CitationForm) -> String {
        switch form {
        case .full: full
        case .short: short
        case .list: list
        }
    }
}

/// One mistake in a citation format: a code and the UTF-8 byte span of the form's
/// text it is about.
struct CatalogCitationDiagnostic: Sendable, Equatable {
    var form: CitationForm
    /// A `CitationDiagnosticCode` raw value, or a code Swift does not know.
    var code: String
    var utf8Start: Int
    var utf8End: Int

    /// The span in `text`, which must be the text the engine checked: nil when
    /// it runs out of range or does not start and end on a character boundary.
    func range(in text: String) -> Range<String.Index>? {
        guard utf8Start >= 0, utf8End >= utf8Start,
              let start = text.utf8.index(text.utf8.startIndex, offsetBy: utf8Start, limitedBy: text.utf8.endIndex),
              let end = text.utf8.index(text.utf8.startIndex, offsetBy: utf8End, limitedBy: text.utf8.endIndex),
              start.samePosition(in: text) != nil, end.samePosition(in: text) != nil
        else { return nil }
        return start ..< end
    }
}

/// A type's formats with the mistakes in them: what `citationFormats` reads and
/// what `updateSourceType` answers when it was sent formats.
struct CatalogCitationFormatsReply: Sendable, Equatable {
    var formats: CatalogCitationFormats
    var diagnostics: [CatalogCitationDiagnostic] = []
}

/// One run of a rendered citation: its text and whether it is italic.
struct CatalogCitationRun: Sendable, Equatable {
    var text: String
    var italic: Bool
}

/// A rendered format: its runs, and the same text plain.
struct CatalogCitationRender: Sendable, Equatable {
    var runs: [CatalogCitationRun] = []
    var plain: String = ""
}

/// One Citation rendered for a provenance sheet's records: its full and short forms.
struct CatalogRenderedCitation: Sendable, Equatable {
    var citationID: String
    var full: CatalogCitationRender
    var short: CatalogCitationRender
}

/// One (owner, Property) pair of a provenance sheet's request.
struct CatalogProvenancePair: Sendable, Hashable {
    var ownerID: String
    var propertyID: String
}

/// What a provenance sheet asks to read: the (owner, Property) pairs of a
/// field row, or a Person's life row by kind.
enum CatalogProvenanceRequest: Sendable, Hashable {
    case fields([CatalogProvenancePair])
    case derived(personID: String, kind: CatalogDerivedRowKind)
}

/// What a provenance sheet reads while it is shown: its row's owners with their
/// records, those records' Citations' renders by Citation id, and what they read.
struct CatalogProvenanceSheetRead: Sendable, Equatable {
    var owners: [CatalogOwnerField] = []
    var citations: [String: CatalogRenderedCitation] = [:]
    var inputs: CatalogPageInputs = .init()

    init(owners: [CatalogOwnerField] = [], citations: [String: CatalogRenderedCitation] = [:], inputs: CatalogPageInputs = .init()) {
        self.owners = owners
        self.citations = citations
        self.inputs = inputs
    }
}

/// One way to answer a needed placeholder: a metadata field or a built-in. A built-in has its level; a
/// field has none when the format reads it from the nearest level that holds it, and the Source in the
/// list form.
struct CatalogCitationOption: Sendable, Equatable {
    var level: Level?
    var field: CatalogMetadataField?
    var builtin: CitationBuiltin?
}

/// What a Source type's citation formats ask of one field on a board (the wire `CitationRequirement`).
/// The engine decides every part; Swift only reads them.
struct CatalogCitationRequirement: Sendable, Equatable {
    var need: CitationNeed
    /// Another option of every needed chain the field heads already has a value. Set only on a needed field.
    var metElsewhere: Bool
    /// The later options of those chains, in chain order. Set only on a needed field.
    var alternatives: [CatalogCitationOption]

    /// The ids of the fields the alternatives name, whose labels a needed head's mark draws.
    var fieldIds: Set<String> {
        Set(alternatives.compactMap { $0.field?.id })
    }

    /// The mark a row draws. A value has none; a needed field nothing else answers is `.needed`; a
    /// needed field met elsewhere, and a used one, is `.used`. The one rule every board, list and
    /// header calls.
    func mark(hasValue: Bool) -> CitationMark? {
        if hasValue { return nil }
        return need == .needed && !metElsewhere ? .needed : .used
    }
}

/// One form rendered for one Source, with what it lacks (one chain per needed
/// placeholder no option answers) and what is wrong with unsaved text.
struct CatalogCitationPreview: Sendable, Equatable {
    var render: CatalogCitationRender = .init()
    var missing: [[CatalogCitationOption]] = []
    var diagnostics: [CatalogCitationDiagnostic] = []
}

/// One placeholder a form can hold, as completion lists it.
struct CatalogCitationPlaceholder: Sendable, Equatable, Identifiable {
    /// What the row is, never its text: `"<level>.<builtin>[:<option>]"` for a
    /// built-in and `"meta#<field id>"` for a field, so two fields with one
    /// key are two rows.
    var id: String
    /// A built-in's level; nil for a field row, which has none.
    var level: Level?
    var builtin: CitationBuiltin?
    var option: CitationOption?
    var field: CatalogMetadataField?
    /// The whole placeholder: `{meta.line_number}`.
    var text: String
    /// What sits inside the braces: `meta.line_number`.
    var ref: String
}

extension [CatalogSourceType] {
    /// The `iconKey` of the type with this id; nil when the id is nil or unlisted.
    func iconKey(forTypeID typeID: String?) -> String? {
        first { $0.id == typeID }?.iconKey
    }

    /// The `label` of the type with this id; nil when the id is nil or unlisted.
    func label(forTypeID typeID: String?) -> String? {
        first { $0.id == typeID }?.label
    }
}

/// One `source_type_metadata_fields` join row: a field a type suggests, in its
/// stored order; every board of a Source of the type offers it. Suggestions are
/// not a schema — a source of the type may leave any of them blank.
struct CatalogTypeSuggestion: Sendable, Equatable, Identifiable {
    var field: CatalogMetadataField
    var sortOrder: Int

    var id: String { field.id }
}

/// What an assign or remove of a type's suggested field answers: the type's
/// list after the write, and the engine's suggested-field count for the
/// type (`CatalogSourceType.suggestedFieldCount`), so no caller derives the
/// count from the list.
struct CatalogTypeSuggestionEdit: Sendable, Equatable {
    var suggestions: [CatalogTypeSuggestion]
    var suggestedFieldCount: Int
}

struct CatalogMetadataField: Sendable, Equatable, Identifiable {
    var id: String
    var key: String
    var origin: String
    var label: String
    var dataType: String
    var description: String
    /// What a value of this field marked unknown prints ("n.p."); empty when none.
    var unknownText: String = ""
    /// How many Sources, Artifacts, Evidence graphs and Citations already carry a value for this field. Deleting is
    /// only allowed at 0 — the engine refuses otherwise
    /// (`metadatafields.in_use`). Only `listMetadataFields` and
    /// `updateMetadataField` populate it.
    var usedBy: Int = 0
}

struct CatalogMetadataEntry: Sendable, Equatable, Identifiable {
    var id: String { field.id }
    var field: CatalogMetadataField
    var valueText: String
    var hasValue: Bool
    var suggested: Bool
    var sortOrder: Int32
    /// The web link Go computed for a url-typed value (`sourcemetadata.WorkspaceEntry.OpenHref`);
    /// empty when the value is not one.
    var openHref: String = ""
    /// The value the owner inherits from the nearest level above it, printed as a
    /// citation prints it; nil when nothing above holds the field.
    var inherited: CatalogInheritedMetadataValue? = nil
    /// The board keeps this entry with no value of its own (the type suggests the
    /// field, or its citation formats head it): clearing the value leaves the row.
    var staysWithoutValue: Bool = false
    /// The mark the engine settled for this value; nil is no mark.
    var mark: CatalogValueMark? = nil
    /// The value as a citation prints it (the field's unknown text, or the text in square brackets),
    /// set by the engine for a marked value; empty for an unmarked one or an unknown value whose
    /// field prints no unknown text.
    var displayText: String = ""
    /// What the citation formats ask of this field; nil when none reads it.
    var requirement: CatalogCitationRequirement? = nil
    /// The source list citation format reads this field from the Source, which has no value for it,
    /// and this owner has one (`sourcemetadata.WorkspaceEntry.ListBelow`). Never set on a Source's board.
    var listBelow: Bool = false

    /// `openHref` as a URL, or nil when Go computed no link.
    var openURL: URL? {
        URL(engineHref: openHref)
    }

    /// True when the field is needed for the citation, whatever the entry holds.
    var isNeeded: Bool { requirement?.need == .needed }

    /// An empty row the researcher may dismiss: no value and not needed. The engine refuses
    /// dismissing a needed field (`sourcemetadata.DismissSuggestion`).
    var isDismissible: Bool { !hasValue && !isNeeded }

    /// The ids of every field this entry shows: its own, and the fields of its requirement's
    /// later options (a needed head's mark names them).
    var fieldIds: Set<String> {
        var ids: Set<String> = [field.id]
        ids.formUnion(requirement?.fieldIds ?? [])
        return ids
    }

    /// The mark the row draws; nil for a row with a value or a field no format reads.
    var citationMark: CitationMark? { requirement?.mark(hasValue: hasValue) }
}

/// The value a board entry's owner inherits (the wire `InheritedMetadataValue`).
struct CatalogInheritedMetadataValue: Sendable, Equatable {
    /// The value as a citation prints it: the field's unknown text for a value
    /// marked unknown (empty when the field has none), the text in square
    /// brackets when supplied.
    var displayText: String
    var mark: CatalogValueMark?
    /// The level that holds it.
    var level: Level
    /// The web link Go computed for a url-typed value; empty when it is not one.
    var openHref: String = ""

    /// `openHref` as a URL, or nil when Go computed no link.
    var openURL: URL? {
        URL(engineHref: openHref)
    }
}

/// What holds metadata: a Source, an Artifact, an Evidence graph or a Citation. Mirrors the
/// wire `MetadataOwner`; Go refuses a level that holds none.
struct MetadataOwner: Sendable, Hashable {
    var level: Level
    var id: String
}

/// A new Source's board read: the type the sheet shows, the Source whose metadata it starts from,
/// and the date and its mark the type's citation formats read. Mirrors `sourcemetadata.NewSource`.
struct CatalogNewSource: Sendable, Equatable {
    var sourceTypeID: String
    var seedSourceID: String
    var date: CatalogDateValueInput?
    var dateMark: CatalogValueMark?
}

/// What a form holds for an owner's metadata until its one Save: one value per field, and
/// layout rows written as given. Mirrors the wire `MetadataDraft` (`sourcemetadata.Draft`).
struct CatalogMetadataDraft: Sendable, Equatable {
    var values: [Value] = []
    var layout: [LayoutRow] = []

    struct Value: Sendable, Equatable {
        var fieldID: String
        var valueText: String
        var mark: CatalogValueMark? = nil
    }

    struct LayoutRow: Sendable, Equatable {
        var fieldID: String
        var sortOrder: Int32
        var dismissed: Bool
    }
}

extension Array where Element == CatalogMetadataEntry {
    /// The rows in `fieldIDs` order (ids with no row, and repeats of an id already placed,
    /// skipped), then the rows the ids left out in their current order. Every row's
    /// `sortOrder` becomes its index. The one client reorder rule.
    func reordered(by fieldIDs: [String]) -> [CatalogMetadataEntry] {
        var byID: [String: CatalogMetadataEntry] = [:]
        for row in self { byID[row.field.id] = row }
        var next: [CatalogMetadataEntry] = []
        for id in fieldIDs {
            guard let row = byID.removeValue(forKey: id) else { continue }
            next.append(row)
        }
        for row in self where byID[row.field.id] != nil {
            next.append(row)
        }
        for i in next.indices { next[i].sortOrder = Int32(i) }
        return next
    }
}

struct CatalogSourceWorkspace: Sendable, Equatable {
    var source: CatalogSource
    var notes: [CatalogSourceNote]
    var metadata: [CatalogMetadataEntry]
    var artifacts: [CatalogArtifact]
    /// Nil when no assessment row (UI may display Standard without a row).
    var credibility: CatalogCredibilityAssessment?
    /// Each Artifact's copy details, keyed by Artifact id.
    var artifactMetadata: [String: [CatalogMetadataEntry]] = [:]
    /// Each Evidence graph's metadata, keyed by graph id.
    var graphMetadata: [String: [CatalogMetadataEntry]] = [:]
    /// What the Source's type's citations need of the date; nil for none.
    var dateRequirement: CatalogCitationRequirement? = nil

    /// The ids of every field a board of this workspace shows: the Source's, each Artifact's and
    /// each graph's, with the option fields their requirements and the date requirement name (a
    /// needed head's mark draws those fields' labels).
    var metadataFieldIds: Set<String> {
        metadata.reduce(into: Set<String>()) { $0.formUnion($1.fieldIds) }
            .union(artifactMetadata.values.flatMap { $0.flatMap(\.fieldIds) })
            .union(graphMetadata.values.flatMap { $0.flatMap(\.fieldIds) })
            .union(dateRequirement?.fieldIds ?? [])
    }

    /// The rows an owner's board shows from this workspace, or nil when the
    /// workspace holds no board for that owner (another Source, an Artifact not
    /// on this Source). The workspace does not list graphs (the graph list
    /// does), so every graph id has a board here, empty when the read predates it.
    func metadataRows(for owner: MetadataOwner) -> [CatalogMetadataEntry]? {
        switch owner.level {
        case .source:
            return owner.id == source.id ? metadata : nil
        case .artifact:
            return artifacts.contains { $0.id == owner.id } ? (artifactMetadata[owner.id] ?? []) : nil
        case .graph:
            return graphMetadata[owner.id] ?? []
        case .citation:
            return nil
        }
    }

    /// Replaces an owner's rows. Returns false and writes nothing for a Source
    /// or Artifact this workspace does not hold, and for rows equal to what it holds (an Evidence
    /// graph it holds no entry for reads as `[]`, so `[]` for it is equal); an Evidence graph's
    /// other rows are always stored (the graph list says which graphs the Source has).
    @discardableResult
    mutating func setMetadataRows(_ rows: [CatalogMetadataEntry], for owner: MetadataOwner) -> Bool {
        guard let held = metadataRows(for: owner), held != rows else { return false }
        switch owner.level {
        case .source:
            metadata = rows
        case .artifact:
            artifactMetadata[owner.id] = rows
        case .graph:
            graphMetadata[owner.id] = rows
        case .citation:
            return false
        }
        return true
    }

    /// Writes one page row into the workspace. Returns false and changes nothing when the
    /// workspace already holds it (an equal row) or lacks what it names (an owner it cannot place).
    @discardableResult
    mutating func write(_ write: CatalogSourcePageWrite) -> Bool {
        switch write {
        case .metadataRows(let owner, let entries):
            return setMetadataRows(entries, for: owner)
        case .note(let note):
            return notes.upsert(note)
        case .credibility(let assessment):
            guard credibility != assessment else { return false }
            credibility = assessment
            return true
        case .artifact(let art):
            return artifacts.upsert(art)
        }
    }
}

extension CatalogSourceWorkspace: CatalogRemovableRows {
    /// Drops the Artifacts (with their copy details) or the notes a write deleted; another
    /// entity holds no rows here.
    mutating func removeRows(of entity: CatalogDeletedEntity, ids: Set<String>) -> Bool {
        switch entity {
        case .artifact:
            let removed = artifacts.removeAll(ids: ids)
            var hadMetadata = false
            for id in ids where artifactMetadata.removeValue(forKey: id) != nil { hadMetadata = true }
            return removed || hadMetadata
        case .sourceNote:
            return notes.removeAll(ids: ids)
        case .handle, .evidenceGraph, .metadataField, .source, .sourceType, .observation:
            return false
        }
    }
}

struct CatalogDateValueInput: Sendable, Equatable {
    var kind: String
    var qualifier: String = ""
    var calendar: String = "gregorian"
    var startYear: Int32?
    var startMonth: Int32?
    var startDay: Int32?
    var startHour: Int32?
    var startMinute: Int32?
    var startSecond: Int32?
    var startMillisecond: Int32?
    var startTZ: String = ""
    var endYear: Int32?
    var endMonth: Int32?
    var endDay: Int32?
    var endHour: Int32?
    var endMinute: Int32?
    var endSecond: Int32?
    var endMillisecond: Int32?
    var endTZ: String = ""
    var phrase: String = ""
}

/// Aggregate workspace chrome counts from one catalog open.
struct WorkspaceNavCounts: Sendable, Equatable {
    var sources: Int
    /// Unmerged handles of each primary kind, by the sidebar section that lists
    /// them. A section the engine does not send, or this app does not know, is
    /// absent.
    var conclusions: [WorkspaceSection: Int] = [:]
}

extension URL {
    /// An href Go built (`urlshape.Href`) as a URL, or nil when Go computed no link.
    init?(engineHref: String) {
        guard !engineHref.isEmpty else { return nil }
        self.init(string: engineHref)
    }
}

protocol GenealogyStore: Sendable {
    func installIdentity(identityDir: String) async throws -> InstallIdentity?
    /// The browser-ready form of a link found in a document, or "" when it is not a web address.
    /// Go owns the rule (`urlshape.Href`); no catalog is read.
    func openHref(address: String) async throws -> String
    func completeOnboarding(
        identityDir: String,
        parentDir: String,
        displayName: String,
        familyName: String
    ) async throws -> OnboardingResult
    func signOut(identityDir: String) async throws
    func activeProject(identityDir: String) async throws -> String?
    func listProjectUsers(projectDir: String) async throws -> [InstallIdentity]
    func openProject(
        identityDir: String,
        projectDir: String,
        displayName: String,
        adoptUserID: String
    ) async throws -> OnboardingResult
    func removeActiveProject(identityDir: String) async throws
    /// Releases the held exclusive catalog session for `projectDir` (workspace leave).
    func closeCatalogSession(projectDir: String) async throws
    func projectInfo(projectDir: String) async throws -> ProjectInfo

    /// The project's Sources, newest first; with `sourceIDs`, just those Sources' rows in the same
    /// order, an id that is no longer a Source adding no row. No ids reads every Source.
    func listSources(projectDir: String, sourceIDs: [String]) async throws -> [CatalogSource]
    func getSourceWorkspace(projectDir: String, sourceID: String) async throws -> CatalogSourceWorkspace
    /// The board a sheet shows for an owner at `level`: its type's suggestions, then the fields the
    /// type's citation formats head there. Add mode names the owners directly above a new owner in
    /// `parents` (a new Artifact's or graph's Source; a new Citation's graph and Artifact) and no
    /// `owner`; edit mode names the existing `owner` and no parents. `metadata` is the draft the sheet
    /// holds: laid over what the owner stores and annotated as Apply would save it, nil leaving the
    /// stored metadata as it is (none in add mode). `newSource` is a new Source's board at level `source`
    /// (Copy Source), in place of `parents` and `owner`: laid out against its type, starting from the
    /// seed Source's metadata. The engine's read (`GetDraftMetadataBoard`), so no caller builds the
    /// rows itself.
    func getDraftMetadataBoard(
        projectDir: String,
        parents: [MetadataOwner],
        level: Level,
        owner: MetadataOwner?,
        newSource: CatalogNewSource?,
        metadata: CatalogMetadataDraft?
    ) async throws
        -> [CatalogMetadataEntry]
    /// Creates a Source in one audited write and returns it with the write's effects.
    /// `fields` is the whole head: a nil date is undated, `isPrivate` creates it not public, and the
    /// engine settles `dateMark` against the date.
    func createSource(
        projectDir: String,
        userID: String,
        fields: CatalogSourceFieldsInput
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    /// Copies a Source in one audited write: a new Source whose head is `fields` (the sheet's title,
    /// type, description, Private, and date with its mark; nothing of the original's head is read),
    /// plus the original's metadata with its layout (always), `metadata` laid over it (nil: the
    /// original's as stored), and, each only when chosen, its credibility and the listed Artifacts.
    /// Notes, Subjects, Citations, Observations, graphs and the cover are never copied.
    func copySource(
        projectDir: String,
        userID: String,
        sourceID: String,
        fields: CatalogSourceFieldsInput,
        metadata: CatalogMetadataDraft?,
        copyCredibility: Bool,
        artifactIDs: [String]
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    func deleteSource(projectDir: String, userID: String, sourceID: String) async throws -> CatalogWriteEffects
    func updateSource(
        projectDir: String,
        userID: String,
        sourceID: String,
        sourceTypeID: String,
        title: String,
        description: String
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    /// Pin a raster Artifact as cover, or revert to the Source type icon (`type_icon`).
    /// Non-image Files (PDF, …) cannot be cover.
    func setSourceCover(
        projectDir: String,
        userID: String,
        sourceID: String,
        coverMode: String,
        primaryArtifactID: String
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    /// Set the Source's own date and its mark, or clear the date with nil. The engine settles `mark`
    /// against the date; a nil mark clears a stored one.
    func setSourceDate(
        projectDir: String,
        userID: String,
        sourceID: String,
        date: CatalogDateValueInput?,
        mark: CatalogValueMark?
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    /// Mark the Source public (`true`) or Private (`false`).
    func setSourcePublic(
        projectDir: String,
        userID: String,
        sourceID: String,
        isPublic: Bool
    ) async throws -> (CatalogSource, CatalogWriteEffects)
    func addSourceNote(projectDir: String, userID: String, sourceID: String, body: String) async throws
        -> (CatalogSourceNote, CatalogWriteEffects)
    func updateSourceNote(projectDir: String, userID: String, noteID: String, body: String) async throws
        -> (CatalogSourceNote, CatalogWriteEffects)
    func deleteSourceNote(projectDir: String, userID: String, noteID: String) async throws -> CatalogWriteEffects
    /// Set the owner's value for a field. Returns the owner's whole board in display order.
    func setMetadata(
        projectDir: String,
        userID: String,
        owner: MetadataOwner,
        fieldID: String,
        valueText: String,
        mark: CatalogValueMark?
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    /// Clear the owner's value for a field: a suggested field stays as an empty suggestion, any other leaves.
    /// Returns the owner's whole board in display order.
    func clearMetadata(
        projectDir: String, userID: String, owner: MetadataOwner, fieldID: String
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    /// Permanently dismiss an unfilled type suggestion for this owner.
    /// Returns the owner's whole board in display order.
    func dismissMetadataSuggestion(
        projectDir: String,
        userID: String,
        owner: MetadataOwner,
        fieldID: String
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    /// Persist display order for the owner's visible metadata rows (field ids in order).
    /// Returns the owner's whole board in display order.
    func reorderMetadata(
        projectDir: String,
        userID: String,
        owner: MetadataOwner,
        fieldIDs: [String]
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects)
    /// `graphIDs` nil is every graph of the Source; `[]` is none. `metadata` nil sends none (the write
    /// leaves metadata as it is, or a new owner holds none); otherwise the owner's stored values and
    /// listed layout rows become it, in the same write. Answers the Artifact's board after the write.
    func createArtifact(
        projectDir: String,
        userID: String,
        sourceID: String,
        fileID: String,
        label: String,
        description: String,
        graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (artifact: CatalogArtifact, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects)
    func deleteArtifact(projectDir: String, userID: String, artifactID: String) async throws -> CatalogWriteEffects
    /// `graphIDs` nil leaves the Artifact's links as they are; otherwise it is
    /// the full set, and `[]` is none. `metadata` nil sends none (the write leaves metadata as it is);
    /// otherwise the Artifact's stored values and listed layout rows become it, in the same write.
    /// Answers the Artifact's board after the write.
    func updateArtifact(
        projectDir: String,
        userID: String,
        artifactID: String,
        label: String,
        description: String,
        graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (artifact: CatalogArtifact, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects)
    func ingestArtifactFile(
        projectDir: String,
        userID: String,
        artifactID: String,
        path: String
    ) async throws -> (
        artifact: CatalogArtifact, file: CatalogFileRef, reused: Bool, effects: CatalogWriteEffects,
        thumbnailRefused: Bool
    )
    /// The project's graphs, or one Source's when `sourceID` is set.
    func listEvidenceGraphs(projectDir: String, sourceID: String?) async throws -> [CatalogEvidenceGraph]
    /// `metadata` nil sends none (a new graph holds none); otherwise the graph's stored values and
    /// listed layout rows become it, in the same write. The reply's rows are the new graph's board.
    func createEvidenceGraph(
        projectDir: String,
        userID: String,
        sourceID: String,
        name: String,
        description: String,
        artifactIDs: [String],
        metadata: CatalogMetadataDraft?
    ) async throws -> (graph: CatalogEvidenceGraph, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects)
    /// Empty `artifactIDs` leaves the links unchanged; otherwise it is the full set. `metadata` nil
    /// sends none (the write leaves metadata as it is); otherwise the graph's stored values and
    /// listed layout rows become it, in the same write. The reply's rows are the graph's board after
    /// the write, the stored one when none was sent.
    func updateEvidenceGraph(
        projectDir: String,
        userID: String,
        graphID: String,
        name: String,
        description: String,
        artifactIDs: [String],
        metadata: CatalogMetadataDraft?
    ) async throws -> (metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects)
    func deleteEvidenceGraph(projectDir: String, userID: String, graphID: String) async throws -> CatalogWriteEffects
    /// Which of `pairs` an edit would unlink that the engine refuses, in pair order.
    func getEvidenceGraphUnlinkImpact(
        projectDir: String,
        pairs: [CatalogEvidenceGraphArtifactPair]
    ) async throws -> [CatalogEvidenceGraphUnlinkBlock]
    /// What moving the seed's bundle to `targetSourceID` would move and leave. With no
    /// target there is no credibility comparison and no same-Source check.
    func getSourceMoveImpact(
        projectDir: String,
        seed: CatalogSourceMoveSeed,
        targetSourceID: String?
    ) async throws -> CatalogSourceMoveImpact
    /// Moves the seed's whole bundle to another Source in one write.
    func moveToSource(
        projectDir: String,
        userID: String,
        seed: CatalogSourceMoveSeed,
        targetSourceID: String
    ) async throws -> CatalogSourceMoveResult
    func listSourceCredibilityGrades(projectDir: String) async throws -> [CatalogCredibilityGrade]
    func upsertSourceCredibilityAssessment(
        projectDir: String,
        userID: String,
        sourceID: String,
        gradeID: String,
        argument: String
    ) async throws -> (CatalogCredibilityAssessment, CatalogWriteEffects)
    func listSourceTypes(projectDir: String) async throws -> [CatalogSourceType]
    /// `key` is never accepted from the caller — the engine mints it as a
    /// kebab-case slug of `label`, the same rule `createMetadataField` uses.
    func createSourceType(
        projectDir: String,
        userID: String,
        label: String,
        description: String,
        iconKey: String
    ) async throws -> (CatalogSourceType, CatalogWriteEffects)
    /// Starts a new `user` type from `typeID`, with the parts chosen, in one
    /// audited write: its icon, description, citation formats (as stored), and
    /// the suggested fields when `copySuggestions`, in order. The key is minted from
    /// `label` as `createSourceType` does. Sources of the type and their values
    /// are never copied. The reply's type carries `suggestedFieldCount`.
    func copySourceType(
        projectDir: String,
        userID: String,
        typeID: String,
        label: String,
        copyIcon: Bool,
        copyDescription: Bool,
        copyFormats: Bool,
        copySuggestions: Bool
    ) async throws -> (CatalogSourceType, CatalogWriteEffects)
    /// A type's three citation formats. A stored text that does not parse comes
    /// back as stored.
    func citationFormats(projectDir: String, typeID: String) async throws -> CatalogCitationFormatsReply
    /// Patches label, description, and icon for a `user` or `provenencia` type.
    /// The key never changes here, so a rename keeps existing sources
    /// attached. Fails for `plugin:…` rows. `formats`, when not nil, is saved in
    /// the same write and the reply carries what is stored and any mistakes; with
    /// a mistake nothing is saved. The reply is nil when no formats were sent.
    func updateSourceType(
        projectDir: String,
        userID: String,
        typeID: String,
        label: String,
        description: String,
        iconKey: String,
        formats: CatalogCitationFormats?
    ) async throws -> (CatalogSourceType, CatalogCitationFormatsReply?, CatalogWriteEffects)
    /// One provenance sheet's read: the owners of the row `request` names, each
    /// field with its records, their Citations rendered, and what the read used.
    func getProvenanceRecords(projectDir: String, request: CatalogProvenanceRequest) async throws
        -> CatalogProvenanceSheetRead
    /// One form rendered for one Source of a type (nil for none), against
    /// `format` (unsaved text with fields by key; nil renders the stored form).
    /// With no Source and a format, only its diagnostics come back.
    func renderCitationPreview(
        projectDir: String,
        form: CitationForm,
        format: String?,
        fieldChoices: [String: String],
        sourceID: String?
    ) async throws -> CatalogCitationPreview
    /// The placeholders a form can hold, in the order completion shows them.
    func citationPlaceholders(projectDir: String, form: CitationForm) async throws -> [CatalogCitationPlaceholder]
    /// Deletes a type no source refers to. Suggestion joins cascade; the
    /// fields they named stay in the vocabulary.
    func deleteSourceType(
        projectDir: String,
        userID: String,
        typeID: String
    ) async throws -> CatalogWriteEffects
    /// A type's suggested fields, in order: one list per type.
    func listTypeSuggestions(projectDir: String, typeID: String) async throws
        -> [CatalogTypeSuggestion]
    /// Attaches an existing field to a type at the end of its order. Assigning
    /// a field the type already suggests is a no-op. Returns the type's whole
    /// suggestion list so the caller never re-derives order, and the type's
    /// suggested-field count.
    func assignTypeField(
        projectDir: String,
        typeID: String,
        fieldID: String
    ) async throws -> CatalogTypeSuggestionEdit
    /// Detaches a field from a type — the join row only. The field stays in the
    /// vocabulary, and sources already carrying a value for it keep it.
    func removeTypeField(
        projectDir: String,
        typeID: String,
        fieldID: String
    ) async throws -> CatalogTypeSuggestionEdit
    func listMetadataFields(projectDir: String) async throws -> [CatalogMetadataField]
    /// `key` is never accepted from the caller — the engine mints it as a
    /// kebab-case slug of `label` (see `FieldSlug.kebab` for the client-side
    /// preview mirror).
    func createMetadataField(
        projectDir: String,
        userID: String,
        label: String,
        dataType: String,
        description: String,
        unknownText: String
    ) async throws -> (CatalogMetadataField, CatalogWriteEffects)
    /// Patches label, description and unknown text for a `user` or `provenencia` field ("" clears the unknown text).
    /// The key and data type never change here. Fails for `plugin:…` rows.
    func updateMetadataField(
        projectDir: String,
        userID: String,
        fieldID: String,
        label: String,
        dataType: String,
        description: String,
        unknownText: String
    ) async throws -> (CatalogMetadataField, CatalogWriteEffects)

    func deleteMetadataField(
        projectDir: String,
        userID: String,
        fieldID: String
    ) async throws -> CatalogWriteEffects
    /// One catalog open: sidebar totals for Sources and unmerged handles.
    func workspaceNavCounts(projectDir: String) async throws -> WorkspaceNavCounts
    /// The project's default name-format orders. Empty lists mean the catalog
    /// has no stored profile, so display keeps stored part order.
    func nameFormat(projectDir: String) async throws -> NameFormatOrders
    /// Catalog search (S3-07+). Empty / whitespace query → empty hits. `kinds`
    /// restricts hits to those kinds; empty is the default set (every searchable kind).
    /// A nil `location` gives no section nudge.
    func searchCatalog(
        projectDir: String,
        query: String,
        location: WorkspaceLocation?,
        kinds: [String]
    ) async throws -> [CatalogSearchHit]

    func createSubject(
        projectDir: String,
        userID: String,
        graphID: String,
        subjectTypeID: String,
        label: String,
        description: String,
        placement: CatalogGridCell?
    ) async throws -> (CatalogSubject, CatalogWriteEffects)
    func updateSubject(
        projectDir: String,
        userID: String,
        subjectID: String,
        label: String,
        description: String
    ) async throws -> (CatalogSubject, CatalogWriteEffects)
    func deleteSubject(projectDir: String, userID: String, subjectID: String) async throws -> CatalogWriteEffects
    /// Take a primary Subject's promotion back: its accepted claim and, in the same write, the accepted
    /// claims of the bridges on its Source that have it as an end. When the claim was a handle's last
    /// accepted member, the handle is deleted too. A Subject with no accepted claim writes nothing.
    func unpromoteSubject(projectDir: String, userID: String, subjectID: String) async throws -> CatalogWriteEffects
    /// Read-only: what an Unpromote would remove. `deletes` holds the handles it would delete, nil when
    /// every handle stays; `unpromotedBridgeSubjectIDs` the filed bridges it takes back.
    func getUnpromoteImpact(projectDir: String, subjectID: String) async throws -> CatalogUnpromoteImpact
    /// Choose a gallery likeness as the Person's portrait, or clear it with an empty observationID.
    /// A display choice, not evidence.
    func setPreferredLikeness(
        projectDir: String,
        userID: String,
        entityID: String,
        observationID: String
    ) async throws -> CatalogWriteEffects
    /// Set a handle's research label, or clear it with a blank one. The engine trims and owns the stored value.
    func setResearchLabel(
        projectDir: String,
        userID: String,
        entityID: String,
        label: String
    ) async throws -> CatalogWriteEffects
    /// Propose a handle, New, or Skip for every primary Subject on one Evidence graph (graph alignment),
    /// and what Done will do with each connection. `onlySubjectID` is the one Subject the page is open
    /// on; nil when it promotes all.
    func proposePromoteGraphAlignment(
        projectDir: String,
        graphID: String,
        fixed: [CatalogPromoteGraphAlignmentFixed],
        onlySubjectID: String?
    ) async throws -> CatalogPromoteGraphAlignmentProposal
    /// Apply one Done for one Evidence graph: a claim per row on a handle or New, and bridges.
    /// `seenRevision` is the proposal's revision.
    func applyPromoteGraphAlignment(
        projectDir: String,
        userID: String,
        graphID: String,
        seenRevision: Int64,
        rows: [CatalogPromoteBatchRow]
    ) async throws -> CatalogWriteEffects
    /// Accepted handle of every promoted Subject on one Evidence graph.
    func listSubjectMemberships(projectDir: String, graphID: String) async throws -> [CatalogSubjectMembership]
    /// The title of every Event Subject on one Evidence graph, keyed by Subject id.
    func listEvidenceGraphEventTitles(projectDir: String, graphID: String) async throws -> [String: CatalogSourceEventTitle]
    /// Every unmerged handle of one primary kind as a row summary, in Go's list order for the kind
    /// (Persons by sort name, which leaves honorifics out; Events by date; Places and Organizations
    /// by title), ref-only rows last, each carrying its `listKey`. `entityIDs` limits the read to
    /// those handles' rows, in list order (an unknown, merged or other-kind id is absent); nil lists
    /// every row.
    func listConclusionSummaries(
        projectDir: String,
        kind: EvidencePrimaryKind,
        entityIDs: [String]?
    ) async throws -> [CatalogConclusionSummary]
    /// One handle's fields, auto-reconciled values and outcomes. Throws
    /// `conclusiondetails.not_found` for an unknown or merged handle.
    func getConclusionDetail(projectDir: String, entityID: String) async throws -> CatalogConclusionDetail
    /// A Person's accepted claims grouped by Source, in Go's order (Source title,
    /// then Source ref; claims by Evidence graph name, then ref). Throws
    /// `conclusiondetails.not_found` for an unknown or merged handle.
    func listPersonClaims(projectDir: String, entityID: String) async throws -> CatalogPersonClaims
    /// A Person's family units (S13-04). Throws `conclusiondetails.not_found`
    /// for an unknown or merged handle.
    func getPersonFamily(projectDir: String, entityID: String) async throws -> CatalogPersonFamily
    /// The canonical events a Person took part in, in any role, in Go's date
    /// order (S13-05). Throws `conclusiondetails.not_found` for an unknown or
    /// merged handle, or one that is no Person.
    func listPersonEvents(projectDir: String, entityID: String) async throws -> CatalogPersonTimeline
    /// A Person's Evidence graphs and the lines between them, computed on each
    /// read (S13-27). Throws `conclusiondetails.not_found` for an unknown or
    /// merged handle, or one that is no Person.
    func getPersonRecordLinks(projectDir: String, entityID: String) async throws -> CatalogPersonRecordLinks
    func listSubjects(projectDir: String, graphID: String) async throws -> [CatalogSubject]
    func setSubjectPosition(
        projectDir: String,
        subjectID: String,
        gridX: Int64,
        gridY: Int64
    ) async throws -> CatalogSubjectPosition
    func listSubjectPositions(projectDir: String, graphID: String) async throws -> [CatalogSubjectPosition]

    func createProperty(
        projectDir: String,
        userID: String,
        label: String,
        valueType: String,
        description: String,
        cardinality: String,
        subjectTypeIDs: [String]
    ) async throws -> (CatalogProperty, CatalogWriteEffects)
    func updateProperty(
        projectDir: String,
        userID: String,
        propertyID: String,
        label: String,
        valueType: String,
        description: String,
        cardinality: String
    ) async throws -> (CatalogProperty, CatalogWriteEffects)
    func deleteProperty(projectDir: String, userID: String, propertyID: String) async throws -> CatalogWriteEffects
    func listPropertyTerms(projectDir: String, propertyID: String) async throws -> [CatalogPropertyTerm]
    func createPropertyTerm(
        projectDir: String,
        userID: String,
        propertyID: String,
        label: String,
        description: String
    ) async throws -> (CatalogPropertyTerm, CatalogWriteEffects)
    func assignSubjectTypeProperty(
        projectDir: String,
        userID: String,
        subjectTypeID: String,
        propertyID: String
    ) async throws -> CatalogWriteEffects
    func removeSubjectTypeProperty(
        projectDir: String,
        userID: String,
        subjectTypeID: String,
        propertyID: String
    ) async throws -> CatalogWriteEffects
    func listConnectRules() async throws -> [CatalogConnectRule]

    func createCitedBridge(
        projectDir: String,
        userID: String,
        fromSubjectID: String,
        toSubjectID: String,
        bridgeTypeKey: String,
        description: String,
        artifactID: String,
        locatorJSON: String,
        transcription: String,
        citationDescription: String,
        transcriptionUncertain: Bool,
        transcriptionNote: String,
        citationNotes: [String],
        observations: [CatalogObservationDraft],
        citationID: String?
    ) async throws -> (CatalogSubject, CatalogCitation, [CatalogObservation], CatalogWriteEffects)

    func createCitationWithObservations(
        projectDir: String,
        userID: String,
        graphID: String,
        artifactID: String,
        locatorJSON: String,
        transcription: String,
        description: String,
        transcriptionUncertain: Bool,
        transcriptionNote: String,
        citationNotes: [String],
        observations: [CatalogObservationDraft],
        metadata: CatalogMetadataDraft?
    ) async throws -> (CatalogCitation, [CatalogObservation], CatalogWriteEffects)

    func getCitation(
        projectDir: String,
        graphID: String,
        citationID: String
    ) async throws -> (CatalogCitation, [String], [CatalogObservation])

    func updateCitation(
        projectDir: String,
        userID: String,
        citationID: String,
        locatorJSON: String,
        transcription: String,
        description: String,
        transcriptionUncertain: Bool,
        transcriptionNote: String
    ) async throws -> (CatalogCitation, CatalogWriteEffects)

    /// `depictionInput` is a new region and crop for a depiction Observation;
    /// nil keeps the value named by `observation.valueDepictionID`.
    func updateObservation(
        projectDir: String,
        userID: String,
        observation: CatalogObservation,
        depictionInput: CatalogDepictionValueInput?
    ) async throws -> (CatalogObservation, CatalogWriteEffects)

    func deleteObservation(projectDir: String, userID: String, observationID: String) async throws -> CatalogWriteEffects

    /// Points one Observation at another Citation. A connection row brings its
    /// connection's other rows on the same Citation; the reply lists every row
    /// that moved, as the target Citation lists them.
    func moveObservation(
        projectDir: String,
        userID: String,
        observationID: String,
        citationID: String
    ) async throws -> ([CatalogObservation], CatalogWriteEffects)
    func deleteCitation(projectDir: String, userID: String, citationID: String) async throws -> CatalogWriteEffects

    func getPropertiesWorkspace(projectDir: String) async throws -> PropertiesSnapshot

    func addObservationsToCitation(
        projectDir: String,
        userID: String,
        citationID: String,
        observations: [CatalogObservationDraft]
    ) async throws -> ([CatalogObservation], CatalogWriteEffects)

    func listObservationsByEvidenceGraph(projectDir: String, graphID: String) async throws -> [CatalogObservation]

    func citationCountsByEvidenceGraph(projectDir: String, graphID: String) async throws -> [String: Int]

    func listCitationsByArtifact(
        projectDir: String,
        graphID: String,
        artifactID: String
    ) async throws -> [CatalogListedCitation]

    func listEvidenceGraphProgress(projectDir: String) async throws -> [EvidenceGraphProgress]

    func getEvidenceGraphProgress(projectDir: String, graphID: String) async throws -> EvidenceGraphProgress

    func getDeleteImpact(projectDir: String, kind: DeleteImpactKind, id: String) async throws -> CatalogDeleteImpact

    /// The used-by count (the delete-impact total) of every row of one vocabulary kind, by row id.
    func getUsedBy(projectDir: String, kind: CatalogUsedByKind) async throws -> [String: Int]
}

/// Per-graph Evidence-graph counts for the Sources list (S8-08).
struct EvidenceGraphProgress: Sendable, Equatable, Identifiable {
    var id: String { graphId }
    var graphId: String
    var subjectCount: Int
    var observationCount: Int
    /// Subjects of a Promote primary kind (person, event, place) with an
    /// accepted Identity Claim.
    var filedCount: Int = 0

    static func zeros(graphId: String) -> EvidenceGraphProgress {
        EvidenceGraphProgress(graphId: graphId, subjectCount: 0, observationCount: 0)
    }

    var isZero: Bool {
        subjectCount == 0 && observationCount == 0
    }
}

/// What a Source draft sends for its head, on Add and on Copy: the trimmed title and description, and
/// the date with the mark the sheet holds (the engine settles the mark against the date).
struct CatalogSourceFieldsInput: Sendable, Equatable {
    var sourceTypeID: String
    var title: String
    var description: String
    var date: CatalogDateValueInput?
    var dateMark: CatalogValueMark?
    var isPrivate: Bool
}

/// Draft payload for one Observation insert (FFI ObservationDraft).
struct CatalogObservationDraft: Sendable {
    var subjectID: String
    var propertyID: String
    var polarity: String = ""
    var valueText: String = ""
    var valueInteger: Int64?
    var valueBoolean: Bool? = nil
    var date: CatalogDateValueInput?
    var valueDateID: String = ""
    var nameForm: String = ""
    var nameParts: [CatalogNameValuePart] = []
    var valueNameID: String = ""
    var valueSubjectID: String = ""
    var valueTermID: String = ""
    var notes: [String] = []
    var depiction: CatalogDepictionValueInput?
}

extension GenealogyStore {
    /// Every Source of the project, newest first.
    func listSources(projectDir: String) async throws -> [CatalogSource] {
        try await listSources(projectDir: projectDir, sourceIDs: [])
    }

    func updateObservation(
        projectDir: String,
        userID: String,
        observation: CatalogObservation
    ) async throws -> (CatalogObservation, CatalogWriteEffects) {
        try await updateObservation(
            projectDir: projectDir,
            userID: userID,
            observation: observation,
            depictionInput: nil
        )
    }
}
