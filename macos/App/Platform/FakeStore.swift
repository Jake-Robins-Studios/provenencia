#if DEBUG
import Foundation

/// A pause a test switches on for one store method: while `isOn`, each call
/// suspends in `wait()` until `release()`, so a test can act mid-write. Its own
/// lock guards the flag and the waiting calls, taken only in synchronous
/// members (never across an `await`).
final class FakeHold: @unchecked Sendable {
    private let lock = NSLock()
    private var on = false
    private var waiting: [CheckedContinuation<Void, Never>] = []
    private var watchers: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

    /// While true, a call to `wait()` suspends.
    var isOn: Bool {
        get { lock.withLock { on } }
        set { lock.withLock { on = newValue } }
    }

    /// The number of calls suspended in `wait()`.
    var count: Int { lock.withLock { waiting.count } }

    /// Returns at once when the hold is off at call time, else suspends until `release()`.
    func wait() async {
        guard isOn else { return }
        await withCheckedContinuation { continuation in
            append(continuation)
        }
    }

    /// Resumes the oldest suspended call.
    func release() {
        takeOldest()?.resume()
    }

    /// Resumes the newest suspended call, so a test can answer a later call before an earlier one.
    func releaseNewest() {
        let (newest, due) = lock.withLock { () -> (CheckedContinuation<Void, Never>?, [CheckedContinuation<Void, Never>]) in
            let newest = waiting.popLast()
            return (newest, takeDueWatchers())
        }
        due.forEach { $0.resume() }
        newest?.resume()
    }

    /// Suspends until exactly `n` calls are suspended in `wait()`; returns at once when that
    /// already holds. It has no deadline on purpose: a full-suite run starves the main actor
    /// for longer than any fixed timeout (see `QueryHandleWaiting.swift`'s `waitForSearch`), and
    /// a poll that gave up early would leave the test's `release()` with no waiter and hang it.
    /// Signalled from `append` and `takeOldest`, not polled. It waits for exactly `n`, so pick `n`
    /// from calls the test controls: a count that passes `n` and never comes back waits forever.
    func untilSuspended(_ n: Int) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let ready = lock.withLock { () -> Bool in
                if waiting.count == n { return true }
                watchers.append((n, continuation))
                return false
            }
            if ready { continuation.resume() }
        }
    }

    private func append(_ continuation: CheckedContinuation<Void, Never>) {
        let due = lock.withLock { () -> [CheckedContinuation<Void, Never>] in
            waiting.append(continuation)
            return takeDueWatchers()
        }
        due.forEach { $0.resume() }
    }

    private func takeOldest() -> CheckedContinuation<Void, Never>? {
        let (oldest, due) = lock.withLock { () -> (CheckedContinuation<Void, Never>?, [CheckedContinuation<Void, Never>]) in
            let oldest = waiting.isEmpty ? nil : waiting.removeFirst()
            return (oldest, takeDueWatchers())
        }
        due.forEach { $0.resume() }
        return oldest
    }

    /// Removes and returns the watchers whose count now holds. Call with `lock` held.
    private func takeDueWatchers() -> [CheckedContinuation<Void, Never>] {
        let due = watchers.filter { $0.count == waiting.count }.map(\.continuation)
        watchers.removeAll { $0.count == waiting.count }
        return due
    }
}

/// One `FakeStore.copySource` call's arguments, for tests to assert on.
struct CopySourceCall: Equatable, Sendable {
    var fields: CatalogSourceFieldsInput
    var metadata: CatalogMetadataDraft?
    var copyCredibility: Bool
    var artifactIDs: [String]
}

/// One `FakeStore.copySourceType` call's arguments, for tests to assert on.
struct CopySourceTypeCall: Equatable, Sendable {
    var projectDir: String
    var userID: String
    var typeID: String
    var label: String
    var copyIcon: Bool
    var copyDescription: Bool
    var copyFormats: Bool
    var copySuggestions: Bool
}

/// One `FakeStore.updateSourceType` call's arguments, for tests to assert on.
struct UpdateSourceTypeCall: Equatable, Sendable {
    var typeID: String
    var label: String
    var description: String
    var iconKey: String
    /// What was sent as `formats`; nil when the call carried none.
    var formats: CatalogCitationFormats?
}

/// One `FakeStore.renderCitationPreview` call's arguments, for tests to assert on.
struct RenderCitationPreviewCall: Equatable, Sendable {
    var form: CitationForm
    var format: String?
    var fieldChoices: [String: String]
    var sourceID: String?
}

/// In-memory `GenealogyStore` for SwiftUI previews and tests. Not used in the shipped app.
/// Store methods run on the cooperative pool, so callers like the citation
/// composer can have several in flight at once. Every method body that touches
/// the stored properties below does so inside `withState`, which makes each
/// call's reads and writes atomic with respect to other calls. Tests set up and
/// inspect these properties directly, which is safe only while no store call is
/// in flight (i.e. before kicking work off or after awaiting it).
final class FakeStore: GenealogyStore, @unchecked Sendable {
    var identity: InstallIdentity?
    var activeProjectDir: String?
    var catalogUsers: [InstallIdentity]
    var projectInfos: [String: ProjectInfo] = [:]
    var sourcesByProject: [String: [CatalogSource]] = [:]
    var notesBySource: [String: [CatalogSourceNote]] = [:]
    var artifactsBySource: [String: [CatalogArtifact]] = [:]
    /// Every Evidence graph of a project. `createSource` and `copySource` seed a
    /// Default graph for tests; tests may also seed graphs directly, with ids that
    /// differ from their Source's.
    var evidenceGraphsByProject: [String: [CatalogEvidenceGraph]] = [:]
    /// What `getEvidenceGraphUnlinkImpact` returns: each scripted block whose
    /// (graph, Artifact) is a requested pair, in pair order.
    var unlinkImpactBlocks: [CatalogEvidenceGraphUnlinkBlock] = []
    /// What `getSourceMoveImpact` replies, by the seed's id. A seed with no entry is a test bug.
    /// The reply's target fields come from `sourceMoveTargetCredibility`.
    var sourceMoveImpacts: [String: CatalogSourceMoveImpact] = [:]
    /// The credibility labels `getSourceMoveImpact` copies into its reply when a target is given,
    /// by target id; an absent target gives "", "" and false. The engine's rule is Go's, not the fake's.
    var sourceMoveTargetCredibility: [String: (label: String, weighedAs: String, differs: Bool)] = [:]
    var getSourceMoveImpactCalls: [(seed: CatalogSourceMoveSeed, target: String?)] = []
    var getSourceMoveImpactError: Error?
    /// While on, `getSourceMoveImpact` suspends after recording the call and before it replies.
    let getSourceMoveImpactHold = FakeHold()
    /// The effects a successful `moveToSource` returns, as Go would compose them; a test that reads
    /// what a move touched seeds them. The fake composes none.
    var moveToSourceEffects: CatalogWriteEffects = .empty
    var credibilityBySource: [String: CatalogCredibilityAssessment] = [:]
    /// What `getSourceWorkspace` reports as each Source's date requirement.
    var dateRequirementBySource: [String: CatalogCitationRequirement] = [:]
    var credibilityGradesByProject: [String: [CatalogCredibilityGrade]] = [:]
    var sourceTypesByProject: [String: [CatalogSourceType]] = [:]
    var subjectTypesByProject: [String: [CatalogSubjectType]] = [:]
    /// Subjects by Evidence graph id.
    var subjectsByGraph: [String: [CatalogSubject]] = [:]
    /// Accepted Identity Claim per Subject id (Promote): the claim and its handle.
    var membershipBySubject: [String: CatalogSubjectMembership] = [:]
    /// Queued graph-alignment proposals. The first is consumed; the last repeats.
    var promoteProposals: [CatalogPromoteGraphAlignmentProposal] = []
    var proposePromoteGraphAlignmentError: Error?
    var applyPromoteGraphAlignmentError: Error?
    let proposePromoteGraphAlignmentHold = FakeHold()
    let applyPromoteGraphAlignmentHold = FakeHold()
    /// The decided rows the last proposal call held.
    var lastPromoteFixed: [CatalogPromoteGraphAlignmentFixed] = []
    /// The scope the last proposal call was sent: the one Subject the page is open on, nil for all.
    var lastPromoteOnlySubjectID: String?
    /// The last Done the page sent, for tests.
    var lastPromoteBatch: [CatalogPromoteBatchRow]?
    /// Each kind's summaries as Go would compose them, seeded by tests in list order. FakeStore does
    /// not reconcile, walk, order or title them; Go owns those rules (`conclusionsummaries`,
    /// `eventtitle`) and their tests. A kind with no entry lists nothing.
    var seededConclusionSummaries: [EvidencePrimaryKind: [CatalogConclusionSummary]] = [:]
    /// Event card titles Go would choose, per Evidence graph then Subject id.
    var eventTitlesByGraph: [String: [String: CatalogSourceEventTitle]] = [:]
    /// A handle's detail as Go would compose it, seeded by tests. An id with no seed is unknown:
    /// `getConclusionDetail` throws `conclusionNotFound`.
    var seededConclusionDetails: [String: CatalogConclusionDetail] = [:]
    /// A Person's claims as Go would group them, seeded by tests. An entity
    /// with no seed is unknown, `conclusionNotFound` (an empty list is a seeded Person with none).
    var seededPersonClaims: [String: [CatalogPersonClaimGroup]] = [:]
    /// A Person's family by entity id; an unseeded id throws `conclusionNotFound`.
    var seededPersonFamilies: [String: CatalogPersonFamily] = [:]
    /// A Person's timeline events by entity id; an unseeded id throws `conclusionNotFound`.
    var seededPersonEvents: [String: CatalogPersonTimeline] = [:]
    /// A Person's record links by entity id; an unseeded id throws `conclusionNotFound`.
    var seededPersonRecordLinks: [String: CatalogPersonRecordLinks] = [:]
    /// The Identity Claim Promote wrote per Subject id.
    var claimBySubject: [String: CatalogIdentityClaim] = [:]
    var subjectPositionsBySubject: [String: CatalogSubjectPosition] = [:]
    /// Type↔field suggestion joins by source type id, held in the order they
    /// were assigned — the engine's `sort_order`. One list per type.
    var suggestionsByType: [String: [CatalogTypeSuggestion]] = [:]
    /// The count the engine would report for a type, scripted per type id. The rule behind it
    /// lives in Go, so the fake does not derive it from the lists: a type with no entry reports 0,
    /// and a test that checks a count seeds it.
    var suggestedFieldCounts: [String: Int] = [:]
    var fieldsByProject: [String: [CatalogMetadataField]] = [:]
    var propertiesByProject: [String: [CatalogProperty]] = [:]
    /// Value-type rules `getPropertiesWorkspace` returns; empty unless a test seeds them.
    var valueTypeRules: [CatalogPropertyValueTypeRule] = []
    var propertyTermsByProperty: [String: [CatalogPropertyTerm]] = [:]
    var subjectTypePropertiesByType: [String: [CatalogSubjectTypeProperty]] = [:]
    /// What `getPropertiesWorkspace` returns per type key; a type with no entry has none. A test
    /// that needs Go's presentations seeds `goSubjectTypePresentations()`.
    var subjectTypePresentations: [String: CatalogSubjectTypePresentation] = [:]
    var connectRules: [CatalogConnectRule] = CatalogConnectRule.productMatrix
    /// Observations by the Evidence graph of their Subject.
    var observationsByGraph: [String: [CatalogObservation]] = [:]
    var edgeObservationIDs: Set<String> = []
    var citationsByID: [String: CatalogCitation] = [:]
    var citationNotesByID: [String: [String]] = [:]
    /// Metadata rows by owner: the one stored map, whatever the level.
    var metadataByOwner: [MetadataOwner: [CatalogMetadataEntry]] = [:]
    /// Project dir for which a catalog RPC has “held” a session (tests only).
    var heldCatalogProjectDir: String?
    /// Ordered store calls for composer / graph tests.
    var recordedCalls: [String] = []
    /// Scripts failures, holds and the call log by `CoreMethod`. A method joins by calling
    /// `try await script.enter(CoreMethod.x, arguments)` first and adding its `CoreMethod` to `wired`.
    let script = FakeScript(wired: [
        CoreMethod.getInstallIdentity, CoreMethod.getOpenHref, CoreMethod.getProjectInfo, CoreMethod.listMetadataFields, CoreMethod.removeActiveProject, CoreMethod.closeCatalogSession,
        CoreMethod.listConclusionSummaries, CoreMethod.getConclusionDetail, CoreMethod.listPersonClaims, CoreMethod.getPersonFamily,
        CoreMethod.getPersonRecordLinks, CoreMethod.listPersonEvents, CoreMethod.getProvenanceRecords, CoreMethod.listSubjectMemberships,
        CoreMethod.moveToSource, CoreMethod.createSource, CoreMethod.updateSourceType, CoreMethod.deleteProperty, CoreMethod.getDeleteImpact, CoreMethod.getPropertiesWorkspace,
        CoreMethod.updateMetadataField, CoreMethod.createProperty, CoreMethod.assignSubjectTypeProperty,
        CoreMethod.addObservationsToCitation, CoreMethod.listPropertyTerms, CoreMethod.updateObservation, CoreMethod.getCitation,
        CoreMethod.moveObservation,
    ])
    /// When set, `listSources` throws instead of returning the in-memory list.
    var listSourcesError: Error?
    /// The graph id of each `listSubjects` call, in order.
    var listSubjectsGraphIDs: [String] = []
    var getSourceWorkspaceCalls = 0
    /// What `getUsedBy` returns, per kind: seeded counts, not a rule.
    var usedByByKind: [CatalogUsedByKind: [String: Int]] = [:]
    /// The kind of each `getUsedBy` call, in order.
    var getUsedByCalls: [CatalogUsedByKind] = []
    var getUsedByError: Error?
    var listEvidenceGraphProgressCalls = 0
    /// The graph id of each `citationCountsByEvidenceGraph` call, in order.
    var citationCountsGraphIDs: [String] = []
    var getEvidenceGraphProgressCalls = 0
    var deleteSourceCalls = 0
    var deleteArtifactCalls = 0
    var updateArtifactCalls = 0
    /// The `graphIDs` of each `createArtifact` call, in order (nil: no links sent).
    var createArtifactGraphIDs: [[String]?] = []
    /// The `graphIDs` of each `updateArtifact` call, in order. The fake moves no link.
    var updateArtifactGraphIDs: [[String]?] = []
    /// The `metadata` of each `createArtifact` call, in order (nil: none sent). The fake applies none.
    var createArtifactMetadata: [CatalogMetadataDraft?] = []
    /// The `metadata` of each `updateArtifact` call, in order. The fake applies none.
    var updateArtifactMetadata: [CatalogMetadataDraft?] = []
    /// The `metadata` of each `createEvidenceGraph` call, in order. The fake applies none.
    var createEvidenceGraphMetadata: [CatalogMetadataDraft?] = []
    /// The `metadata` of each `updateEvidenceGraph` call, in order. The fake applies none.
    var updateEvidenceGraphMetadata: [CatalogMetadataDraft?] = []
    /// The `metadata` of each `createCitationWithObservations` call, in order (nil: none sent). The fake
    /// lays its values over the new Citation's board.
    var createCitationMetadata: [CatalogMetadataDraft?] = []
    /// The `page_label` `listCitationsByArtifact` gives each Citation (absent is none). Seeded, never
    /// computed from the entries: the engine's tests pin how a page is read.
    var listedPageLabels: [String: String] = [:]
    /// When set, `updateArtifact` throws.
    var updateArtifactError: Error?
    /// When set, `createArtifact` records the call and then throws it.
    var createArtifactError: Error?
    /// The id the next `createArtifact` gives the new Artifact (then cleared), so a test can
    /// script `metadataWriteResults` for its reply rows.
    var nextArtifactID: String?
    /// The id the next `createSource` or `copySource` gives the new Source (then cleared), so a
    /// test can script `nextWriteEffects` with a `source_holdings` read for it.
    var nextSourceID: String?
    /// The id the next `createEvidenceGraph` gives the new graph (then cleared), so a test can
    /// script `metadataWriteResults` for its reply rows.
    var nextEvidenceGraphID: String?
    /// When set, `listTypeSuggestions` throws it, on every call.
    var listTypeSuggestionsError: Error?
    /// When set, `assignTypeField` throws it before writing.
    var assignTypeFieldError: Error?
    /// When set, `removeTypeField` throws it before removing.
    var removeTypeFieldError: Error?
    /// The type id of each `listTypeSuggestions` call, in order.
    var listTypeSuggestionsTypeIDs: [String] = []
    /// What `getDraftMetadataBoard` answers, keyed by `draftBoardKey`: `"<parent ids, sorted, joined by commas>/<level rawValue>"`
    /// (one Source parent keys `"<sourceID>/<level rawValue>"`), or `"<owner id>/<level rawValue>"` for an
    /// existing owner, or `"new:<seed Source id>:<source type id>/source"` for a new Source's board (`newSource`);
    /// absent is empty.
    var draftMetadataBoardEntries: [String: [CatalogMetadataEntry]] = [:]
    /// When set, `getDraftMetadataBoard` throws it.
    var draftMetadataBoardError: Error?
    /// The arguments of every `setMetadata` call, in order.
    private(set) var setMetadataCalls: [
        (owner: MetadataOwner, fieldID: String, valueText: String, mark: CatalogValueMark?)
    ] = []
    /// The arguments of every `getDraftMetadataBoard` call, in order.
    private(set) var draftMetadataBoardCalls: [
        (parents: [MetadataOwner], level: Level, owner: MetadataOwner?, newSource: CatalogNewSource?, metadata: CatalogMetadataDraft?)
    ] = []
    /// Awaited first in `getDraftMetadataBoard`, so a test can act while an Add form's read is in flight.
    let draftMetadataBoardHold = FakeHold()
    /// When set, `listCitationsByArtifact` throws it.
    var listCitationsByArtifactError: Error?
    /// Awaited in `createCitationWithObservations` after its call is recorded, so a test can look at
    /// the composer while a first save is in flight.
    let createCitationHold = FakeHold()
    /// Awaited at the start of `listCitationsByArtifact`, so a test can look at the composer while a
    /// Citation list reload is in flight.
    let listCitationsHold = FakeHold()
    /// While on, `updateArtifact` suspends after recording the call and before it
    /// throws or writes, so a test can act mid-save.
    let updateArtifactHold = FakeHold()
    /// Suspends `updateSource` while on, so a test can look at the Source page mid-Save.
    let updateSourceHold = FakeHold()
    /// Suspends `upsertSourceCredibilityAssessment` before it writes while on, so a test can type mid-Save.
    let upsertSourceCredibilityHold = FakeHold()
    /// Suspends `updateSourceType` while on, so a test can look at the page mid-Save.
    let updateSourceTypeHold = FakeHold()
    /// Suspends `assignTypeField` before it writes while on, so a test can look at the page mid-add.
    let assignTypeFieldHold = FakeHold()
    var deleteEvidenceGraphCalls = 0
    var createEvidenceGraphCalls = 0
    var updateEvidenceGraphCalls = 0
    var getEvidenceGraphUnlinkImpactCalls = 0
    /// The pairs of every `getEvidenceGraphUnlinkImpact` call, in order.
    var getEvidenceGraphUnlinkImpactPairs: [CatalogEvidenceGraphArtifactPair] = []
    /// Go's answer for `openHref(address:)` by address (tests); an address not seeded answers "".
    var openHrefByAddress: [String: String] = [:]
    /// Optional Impact override keyed by entity id (tests).
    var deleteImpactByID: [String: CatalogDeleteImpact] = [:]
    /// Optional override for graph-progress rows by graph id (tests). Missing keys compute from subjects/observations.
    var graphProgressByGraph: [String: EvidenceGraphProgress] = [:]
    var listEvidenceGraphProgressError: Error?
    /// While on, `listEvidenceGraphProgress` suspends before it reads.
    let listEvidenceGraphProgressHold = FakeHold()
    var listEvidenceGraphsError: Error?
    /// The `sourceID` of each `listEvidenceGraphs` call, in order (nil: the whole project).
    var listEvidenceGraphsSourceIDs: [String?] = []
    /// While on, `listEvidenceGraphs` suspends after recording the call and before it reads.
    let listEvidenceGraphsHold = FakeHold()
    /// How many times `listSources` was called.
    var listSourcesCalls = 0
    /// The ids of every `listSources(projectDir:sourceIDs:)` call, in order.
    var listSourcesByIDCalls: [[String]] = []
    var createEvidenceGraphError: Error?
    /// Effects every write returns until a test assigns another value.
    var nextWriteEffects: CatalogWriteEffects = .empty
    /// When set, `copySource` throws instead of copying.
    var copySourceError: Error?
    /// What `copySource` was sent, in call order (a refused copy is recorded too).
    private(set) var copySourceCalls: [CopySourceCall] = []
    var updateEvidenceGraphError: Error?
    var getEvidenceGraphUnlinkImpactError: Error?
    var getEvidenceGraphProgressError: Error?
    /// Monotonic stand-in for audit_transactions.revision (Sources Updated sort).
    private var nextAuditRevision: Int64 = 1
    /// When set, `searchCatalog` throws (any search caller's error UI).
    var searchCatalogError: Error?
    /// What `searchCatalog` returns, in this order, filtered to the requested kinds.
    var seededSearchHits: [CatalogSearchHit] = []
    /// When set, `workspaceNavCounts` throws instead of returning counts.
    var workspaceNavCountsError: Error?
    /// Sections the next recounts leave out of the reply, as an engine that
    /// does not know them would.
    var workspaceNavSectionsDropped: Set<WorkspaceSection> = []
    /// Pauses a `workspaceNavCounts` call after it reads its snapshot, so a test can finish a later recount first.
    let workspaceNavCountsHold = FakeHold()
    /// When set, `updateSource` throws (identity title/type/description saves).
    var updateSourceError: Error?
    /// The date sort key `setSourceDate` gives the row (the fake does not derive one); nil leaves it unplaced.
    var nextSourceDateSortKey: Int64?
    /// When set, `setSourceDate` throws.
    var setSourceDateError: Error?
    /// When set, `setSourcePublic` throws.
    var setSourcePublicError: Error?
    /// When set, `setSourceCover` throws.
    var setSourceCoverError: Error?
    /// When set, `getSourceWorkspace` throws.
    var getSourceWorkspaceError: Error?
    /// When set, `addObservationsToCitation` throws after recording the call.
    var addObservationsToCitationError: Error?
    private var depictionSequence = 0
    /// The temporary image path of every depiction input seen, in call order.
    private(set) var recordedDepictionPaths: [String] = []
    /// When set, `reorderMetadata` throws (optimistic move should revert).
    var reorderMetadataError: Error?
    /// When set, `unpromoteSubject` throws (the Unpromote confirm shows the error).
    var unpromoteSubjectError: Error?
    /// Scripted reports for `getUnpromoteImpact` by subject id.
    var unpromoteImpactBySubject: [String: CatalogUnpromoteImpact] = [:]
    var getUnpromoteImpactError: Error?
    var getUnpromoteImpactCalls = 0
    /// While on, `getUnpromoteImpact` suspends after recording the call.
    let getUnpromoteImpactHold = FakeHold()
    /// While on, `unpromoteSubject` suspends after recording the call.
    let unpromoteSubjectHold = FakeHold()
    /// When set, `setPreferredLikeness` throws (the portrait model shows a danger toast).
    var setPreferredLikenessError: Error?
    /// When set, `setResearchLabel` throws (the label dialog shows its error).
    var setResearchLabelError: Error?
    /// When set, `setSubjectPosition` throws (Evidence graph drag should revert).
    var setSubjectPositionError: Error?
    /// While on, each `setSubjectPosition` suspends until released, so
    /// generation-guard tests can order completions without sleeping.
    let setSubjectPositionHold = FakeHold()
    /// Per-call errors assigned in call order; `nil` means that call succeeds.
    var setSubjectPositionErrors: [Error?] = []
    private var setSubjectPositionCallIndex = 0
    var listSubjectsError: Error?
    var listSubjectPositionsError: Error?
    /// While on, `listSubjectPositions` suspends before it reads (after its error check).
    let listSubjectPositionsHold = FakeHold()
    var listConnectRulesError: Error?
    var createPropertyTermError: Error?
    /// When set, `createCitedBridge` throws before it writes.
    var createCitedBridgeError: Error?
    /// When set, `setMetadata` throws (field vs page error tests).
    var setMetadataError: Error?
    /// When set, `addSourceNote` throws (`pageError` surfacing).
    var addSourceNoteError: Error?
    /// When set, `ingestArtifactFile` throws before mutating artifacts.
    var ingestArtifactFileError: Error?
    /// How many times `ingestArtifactFile` was called, refused or not.
    var ingestArtifactFileCalls = 0
    /// When set, `ingestArtifactFile` answers that an image file got no thumbnail.
    var ingestArtifactFileThumbnailRefused = false
    /// When set, `createSourceType` throws instead of the built-in duplicate/slug checks.
    var createSourceTypeError: Error?
    /// What `copySourceType` answers; the fake never computes which parts copy
    /// (the engine's tests do). Nil makes the call throw.
    var copySourceTypeResult: (CatalogSourceType, CatalogWriteEffects)?
    /// When set, `copySourceType` throws instead of answering.
    var copySourceTypeError: Error?
    /// The arguments of every `copySourceType` call, in order.
    private(set) var copySourceTypeCalls: [CopySourceTypeCall] = []
    /// What `citationFormats` answers, by type id; a type with no entry reads as no formats.
    var citationFormatsByType: [String: CatalogCitationFormatsReply] = [:]
    /// When set, `citationFormats` throws.
    var citationFormatsError: Error?
    /// The arguments of every `updateSourceType` call, in order.
    private(set) var updateSourceTypeCalls: [UpdateSourceTypeCall] = []
    /// When set, an `updateSourceType` that carries formats answers this reply and
    /// saves nothing (a refused write); otherwise it stores them in `citationFormatsByType`.
    var updateSourceTypeFormatsReply: CatalogCitationFormatsReply?
    /// What `getProvenanceRecords` answers, by request, as Go would compose it; an unlisted request
    /// answers no owners, no citations and empty inputs.
    var provenanceRecordsReplies: [CatalogProvenanceRequest: CatalogProvenanceSheetRead] = [:]
    /// What `renderCitationPreview` answers, by form; a form with no entry renders nothing.
    var previewReplies: [CitationForm: CatalogCitationPreview] = [:]
    /// The arguments of every `renderCitationPreview` call, in order.
    private(set) var previewCalls: [RenderCitationPreviewCall] = []
    /// When set, `renderCitationPreview` throws.
    var previewError: Error?
    /// Awaited before a `renderCitationPreview` reply.
    let previewHold = FakeHold()

    /// Forgets the calls so far, so a test counts what its next step asks for.
    func resetPreviewCalls() { withState { previewCalls = [] } }
    /// What `citationPlaceholders` answers, by form.
    var placeholdersByForm: [CitationForm: [CatalogCitationPlaceholder]] = [:]
    var lastResult = OnboardingResult(
        projectDir: "/tmp/robins-family.provenencia",
        userID: "00000000-0000-7000-8000-000000000001",
        displayName: "Jake Robins",
        ref: "USR-F4N2P",
        project: ProjectInfo(
            label: "Robins Family",
            folderName: "robins-family.provenencia",
            createdAt: "2026-01-01T00:00:00Z",
            updatedAt: "2026-01-01T00:00:00Z",
            updatedByUserID: "00000000-0000-7000-8000-000000000001",
            updatedByDisplayName: "Jake Robins",
            updatedByRef: "USR-F4N2P",
            uuid: "00000000-0000-7000-8000-0000000000aa"
        )
    )

    /// Guards all mutable state for the duration of each store call's
    /// synchronous work. Recursive so a helper that locks stays safe to call
    /// from inside another locked body.
    private let stateLock = NSRecursiveLock()

    init(
        identity: InstallIdentity? = nil,
        activeProjectDir: String? = nil,
        catalogUsers: [InstallIdentity] = [
            InstallIdentity(
                userID: "00000000-0000-7000-8000-000000000001",
                displayName: "Jake Robins",
                ref: "USR-F4N2P"
            )
        ]
    ) {
        self.identity = identity
        self.activeProjectDir = activeProjectDir
        self.catalogUsers = catalogUsers
    }

    func installIdentity(identityDir: String) async throws -> InstallIdentity? {
        try await script.enter(CoreMethod.getInstallIdentity, identityDir)
        return withState {
            identity
        }
    }

    func openHref(address: String) async throws -> String {
        try await script.enter(CoreMethod.getOpenHref, address)
        return withState {
            openHrefByAddress[address] ?? ""
        }
    }

    func completeOnboarding(
        identityDir _: String,
        parentDir: String,
        displayName: String,
        familyName: String
    ) async throws -> OnboardingResult {
        return withState {
            let folder = ProjectSlug.folderName(from: familyName)
            let projectDir = parentDir + "/" + folder
            let ref = identity?.ref ?? lastResult.ref
            let userID = identity?.userID ?? lastResult.userID
            identity = InstallIdentity(userID: userID, displayName: displayName, ref: ref)
            let now = ISO8601DateFormatter().string(from: Date())
            let info = ProjectInfo(
                label: familyName,
                folderName: folder,
                createdAt: now,
                updatedAt: now,
                updatedByUserID: userID,
                updatedByDisplayName: displayName,
                updatedByRef: ref,
                uuid: UUID().uuidString.lowercased()
            )
            let result = OnboardingResult(
                projectDir: projectDir,
                userID: userID,
                displayName: displayName,
                ref: ref,
                project: info
            )
            activeProjectDir = result.projectDir
            catalogUsers = [InstallIdentity(userID: userID, displayName: displayName, ref: ref)]
            projectInfos[projectDir] = info
            return result
        }
    }

    func activeProject(identityDir _: String) async throws -> String? {
        return withState {
            activeProjectDir
        }
    }

    func listProjectUsers(projectDir _: String) async throws -> [InstallIdentity] {
        return withState {
            catalogUsers
        }
    }

    func openProject(
        identityDir _: String,
        projectDir: String,
        displayName: String,
        adoptUserID: String
    ) async throws -> OnboardingResult {
        return withState {
            if !adoptUserID.isEmpty, let match = catalogUsers.first(where: { $0.userID == adoptUserID }) {
                identity = match
                activeProjectDir = projectDir
                let info = projectInfos[projectDir] ?? ProjectInfo(
                    label: ProjectSlug.labelFromFolder(projectDir),
                    folderName: URL(fileURLWithPath: projectDir).lastPathComponent,
                    createdAt: "",
                    updatedAt: "",
                    updatedByUserID: match.userID,
                    updatedByDisplayName: match.displayName,
                    updatedByRef: match.ref
                )
                return OnboardingResult(
                    projectDir: projectDir,
                    userID: match.userID,
                    displayName: match.displayName,
                    ref: match.ref,
                    project: info
                )
            }
            if identity == nil {
                identity = InstallIdentity(userID: lastResult.userID, displayName: displayName, ref: lastResult.ref)
            }
            let name = identity?.displayName ?? displayName
            let ref = identity?.ref ?? lastResult.ref
            let userID = identity?.userID ?? lastResult.userID
            let info = projectInfos[projectDir] ?? ProjectInfo(
                label: ProjectSlug.labelFromFolder(projectDir),
                folderName: URL(fileURLWithPath: projectDir).lastPathComponent,
                createdAt: "",
                updatedAt: "",
                updatedByUserID: userID,
                updatedByDisplayName: name,
                updatedByRef: ref
            )
            let result = OnboardingResult(
                projectDir: projectDir,
                userID: userID,
                displayName: name,
                ref: ref,
                project: info
            )
            activeProjectDir = projectDir
            projectInfos[projectDir] = info
            return result
        }
    }

    func removeActiveProject(identityDir: String) async throws {
        try await script.enter(CoreMethod.removeActiveProject, identityDir)
        withState {
            activeProjectDir = nil
            // Go closes the held session before it forgets the project.
            heldCatalogProjectDir = nil
        }
    }

    func signOut(identityDir _: String) async throws {
        withState {
            activeProjectDir = nil
            identity = nil
            heldCatalogProjectDir = nil
        }
    }

    func closeCatalogSession(projectDir: String) async throws {
        try await script.enter(CoreMethod.closeCatalogSession, projectDir)
        withState {
            if heldCatalogProjectDir == projectDir {
                heldCatalogProjectDir = nil
            }
        }
    }

    func projectInfo(projectDir: String) async throws -> ProjectInfo {
        try await script.enter(CoreMethod.getProjectInfo, projectDir)
        return withState {
            // Go reads the project through `Do`, which opens the catalog and holds it.
            markCatalogSessionHeld(projectDir)
            if let info = projectInfos[projectDir] {
                return info
            }
            return ProjectInfo(
                label: ProjectSlug.labelFromFolder(projectDir),
                folderName: URL(fileURLWithPath: projectDir).lastPathComponent,
                createdAt: "",
                updatedAt: "",
                updatedByUserID: "",
                updatedByDisplayName: "",
                updatedByRef: ""
            )
        }
    }

    func listSources(projectDir: String, sourceIDs: [String]) async throws -> [CatalogSource] {
        return try withState {
            if sourceIDs.isEmpty { listSourcesCalls += 1 } else { listSourcesByIDCalls.append(sourceIDs) }
            markCatalogSessionHeld(projectDir)
            if let listSourcesError { throw listSourcesError }
            // Match Go `sources.List`: newest-created-first (UUIDv7 / id DESC).
            let rows = (sourcesByProject[projectDir] ?? [])
                .filter { sourceIDs.isEmpty || sourceIDs.contains($0.id) }
                .sorted { $0.id > $1.id }
            return rows.map { enrichCoverFields($0) }
        }
    }

    /// The `draftMetadataBoardEntries` key of a board read: the owner's id when editing, else the
    /// parents' ids sorted, then the level.
    private static func draftBoardKey(
        parents: [MetadataOwner],
        owner: MetadataOwner?,
        newSource: CatalogNewSource? = nil,
        level: Level
    ) -> String {
        if let newSource { return "new:\(newSource.seedSourceID):\(newSource.sourceTypeID)/\(level.rawValue)" }
        let ids = owner.map { $0.id } ?? parents.map(\.id).sorted().joined(separator: ",")
        return "\(ids)/\(level.rawValue)"
    }

    func getDraftMetadataBoard(
        projectDir _: String,
        parents: [MetadataOwner],
        level: Level,
        owner: MetadataOwner?,
        newSource: CatalogNewSource?,
        metadata: CatalogMetadataDraft?
    ) async throws -> [CatalogMetadataEntry] {
        await draftMetadataBoardHold.wait()
        return try withState {
            draftMetadataBoardCalls.append((parents: parents, level: level, owner: owner, newSource: newSource, metadata: metadata))
            if let draftMetadataBoardError { throw draftMetadataBoardError }
            return draftMetadataBoardEntries[Self.draftBoardKey(parents: parents, owner: owner, newSource: newSource, level: level)] ?? []
        }
    }

    func getSourceWorkspace(projectDir: String, sourceID: String) async throws -> CatalogSourceWorkspace {
        return try withState {
            getSourceWorkspaceCalls += 1
            markCatalogSessionHeld(projectDir)
            if let getSourceWorkspaceError { throw getSourceWorkspaceError }
            guard let raw = (sourcesByProject[projectDir] ?? []).first(where: { $0.id == sourceID }) else {
                throw Self.sourceNotFound
            }
            return CatalogSourceWorkspace(
                source: enrichCoverFields(raw),
                notes: notesBySource[sourceID] ?? [],
                metadata: metadataByOwner[MetadataOwner(level: .source, id: sourceID)] ?? [],
                artifacts: artifactsBySource[sourceID] ?? [],
                credibility: credibilityBySource[sourceID],
                artifactMetadata: Dictionary(
                    (artifactsBySource[sourceID] ?? []).map {
                        ($0.id, metadataByOwner[MetadataOwner(level: .artifact, id: $0.id)] ?? [])
                    },
                    uniquingKeysWith: { _, last in last }
                ),
                graphMetadata: Dictionary(
                    (evidenceGraphsByProject[projectDir] ?? []).filter { $0.sourceID == sourceID }.map {
                        ($0.id, metadataByOwner[MetadataOwner(level: .graph, id: $0.id)] ?? [])
                    },
                    uniquingKeysWith: { _, last in last }
                ),
                dateRequirement: dateRequirementBySource[sourceID]
            )
        }
    }

    func createSource(
        projectDir: String,
        userID _: String,
        fields: CatalogSourceFieldsInput
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        try await script.enter(CoreMethod.createSource, fields)
        return withState {
            insertSource(makeSource(fields: fields), projectDir: projectDir)
        }
    }

    /// A new Source as `fields` send it, not yet saved. The engine settles the mark against the date;
    /// the fake keeps it as sent.
    private func makeSource(fields: CatalogSourceFieldsInput) -> CatalogSource {
        let newID = nextSourceID ?? UUID().uuidString.lowercased()
        nextSourceID = nil
        var source = CatalogSource(
            id: newID,
            ref: "SRC-FAKE1",
            sourceTypeID: fields.sourceTypeID,
            title: fields.title,
            description: fields.description
        )
        source.date = fields.date
        source.dateSortKey = fields.date == nil ? nil : nextSourceDateSortKey
        source.dateMark = fields.dateMark
        source.isPublic = !fields.isPrivate
        return source
    }

    func copySource(
        projectDir: String,
        userID _: String,
        sourceID: String,
        fields: CatalogSourceFieldsInput,
        metadata: CatalogMetadataDraft?,
        copyCredibility: Bool,
        artifactIDs: [String]
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        return try withState {
            copySourceCalls.append(CopySourceCall(
                fields: fields, metadata: metadata, copyCredibility: copyCredibility, artifactIDs: artifactIDs
            ))
            if let copySourceError { throw copySourceError }
            guard sourcesByProject[projectDir]?.contains(where: { $0.id == sourceID }) == true else {
                throw StoreBoom.boom
            }
            var copy = makeSource(fields: fields)
            let copyID = copy.id
            // Entries copy as they are; a `suggested` flag can be stale under another type in the fake,
            // and the draft is recorded, not laid over them (the engine's tests pin the overlay).
            metadataByOwner[MetadataOwner(level: .source, id: copyID)] = metadataByOwner[MetadataOwner(level: .source, id: sourceID)]
            if copyCredibility, var assessment = credibilityBySource[sourceID] {
                assessment.id = UUID().uuidString.lowercased()
                assessment.sourceID = copyID
                credibilityBySource[copyID] = assessment
            }
            let chosen = (artifactsBySource[sourceID] ?? []).filter { artifactIDs.contains($0.id) }
            if !chosen.isEmpty {
                artifactsBySource[copyID] = chosen.map { art in
                    var copied = art
                    copied.id = UUID().uuidString.lowercased()
                    copied.ref = "ART-FAKE1"
                    copied.sourceID = copyID
                    return copied
                }
                copy.hasArtifact = true
            }
            return insertSource(copy, projectDir: projectDir)
        }
    }

    func updateSource(
        projectDir: String,
        userID _: String,
        sourceID: String,
        sourceTypeID: String,
        title: String,
        description: String
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        await updateSourceHold.wait()
        return try withState {
            if let updateSourceError { throw updateSourceError }
            return try mutateSource(projectDir: projectDir, sourceID: sourceID) { source in
                source.sourceTypeID = sourceTypeID
                source.title = title
                source.description = description
            }
        }
    }

    /// The one Source write: look the Source up (the engine's not-found for a deleted Source),
    /// apply `change`, stamp the next revision and return it with the effects.
    /// Call inside `withState`.
    private func mutateSource(
        projectDir: String,
        sourceID: String,
        _ change: (inout CatalogSource) throws -> Void
    ) throws -> (CatalogSource, CatalogWriteEffects) {
        var list = sourcesByProject[projectDir] ?? []
        guard let idx = list.firstIndex(where: { $0.id == sourceID }) else {
            throw Self.sourceNotFound
        }
        try change(&list[idx])
        list[idx].updated = CatalogActivity(revision: nextAuditRevision)
        nextAuditRevision += 1
        sourcesByProject[projectDir] = list
        return (enrichCoverFields(list[idx]), nextWriteEffects)
    }

    /// The create time `insertSource` gives a Source that has none, as the engine reads it back.
    static let createdAtStamp = "2026-11-24T10:00:00Z"

    /// The engine's answer for a Person (or other handle) it does not know, merged or deleted.
    static let conclusionNotFound: Error = CoreInvokeError.coded(
        status: 1, code: "conclusiondetails.not_found", kind: .user, params: []
    )

    /// The engine's answer for a deleted Source.
    static let sourceNotFound: Error = CoreInvokeError.coded(
        status: 1, code: "sources.not_found", kind: .notFound, params: []
    )

    func setSourceDate(
        projectDir: String,
        userID _: String,
        sourceID: String,
        date: CatalogDateValueInput?,
        mark: CatalogValueMark?
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        return try withState {
            if let setSourceDateError { throw setSourceDateError }
            return try mutateSource(projectDir: projectDir, sourceID: sourceID) {
                $0.date = date
                $0.dateMark = mark
                $0.dateSortKey = nextSourceDateSortKey
            }
        }
    }

    func setSourcePublic(
        projectDir: String,
        userID _: String,
        sourceID: String,
        isPublic: Bool
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        return try withState {
            if let setSourcePublicError { throw setSourcePublicError }
            return try mutateSource(projectDir: projectDir, sourceID: sourceID) { $0.isPublic = isPublic }
        }
    }

    func setSourceCover(
        projectDir: String,
        userID _: String,
        sourceID: String,
        coverMode: String,
        primaryArtifactID: String
    ) async throws -> (CatalogSource, CatalogWriteEffects) {
        return try withState {
            if let setSourceCoverError { throw setSourceCoverError }
            return try mutateSource(projectDir: projectDir, sourceID: sourceID) { source in
                switch coverMode {
                case "type_icon":
                    source.coverMode = "type_icon"
                    source.primaryArtifactID = ""
                case "artifact":
                    let arts = artifactsBySource[sourceID] ?? []
                    guard let art = arts.first(where: { $0.id == primaryArtifactID }),
                          !art.thumbnailRelPath.isEmpty
                    else {
                        throw StoreBoom.boom
                    }
                    source.coverMode = "artifact"
                    source.primaryArtifactID = primaryArtifactID
                default:
                    throw StoreBoom.boom
                }
            }
        }
    }

    func addSourceNote(projectDir _: String, userID: String, sourceID: String, body: String) async throws
        -> (CatalogSourceNote, CatalogWriteEffects)
    {
        return try withState {
            if let addSourceNoteError { throw addSourceNoteError }
            let author = catalogUsers.first { $0.userID == userID }?.displayName
                ?? identity?.displayName
                ?? ""
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime]
            let note = CatalogSourceNote(
                id: UUID().uuidString.lowercased(),
                sourceID: sourceID,
                body: body,
                authorDisplayName: author,
                createdAt: formatter.string(from: Date())
            )
            notesBySource[sourceID, default: []].append(note)
            bumpActivity(sourceID); return (note, nextWriteEffects)
        }
    }

    func updateSourceNote(projectDir _: String, userID _: String, noteID: String, body: String) async throws
        -> (CatalogSourceNote, CatalogWriteEffects)
    {
        return try withState {
            for (sourceID, notes) in notesBySource {
                if let idx = notes.firstIndex(where: { $0.id == noteID }) {
                    var copy = notes
                    copy[idx].body = body
                    notesBySource[sourceID] = copy
                    bumpActivity(sourceID); return (copy[idx], nextWriteEffects)
                }
            }
            throw StoreBoom.boom
        }
    }

    func deleteSource(projectDir: String, userID _: String, sourceID: String) async throws -> CatalogWriteEffects {
        withState {
            markCatalogSessionHeld(projectDir)
            deleteSourceCalls += 1
            sourcesByProject[projectDir] = (sourcesByProject[projectDir] ?? []).filter { $0.id != sourceID }
            notesBySource[sourceID] = nil
            artifactsBySource[sourceID] = nil
            for graphID in graphIDsOfSource(sourceID) {
                subjectsByGraph[graphID] = nil
                observationsByGraph[graphID] = nil
                eventTitlesByGraph[graphID] = nil
                graphProgressByGraph[graphID] = nil
            }
            for (project, graphs) in evidenceGraphsByProject {
                evidenceGraphsByProject[project] = graphs.filter { $0.sourceID != sourceID }
            }
            metadataByOwner[MetadataOwner(level: .source, id: sourceID)] = nil
            credibilityBySource[sourceID] = nil
            return nextWriteEffects
        }
    }

    func deleteSourceNote(projectDir _: String, userID _: String, noteID: String) async throws -> CatalogWriteEffects {
        withState {
            for (sourceID, notes) in notesBySource where notes.contains(where: { $0.id == noteID }) {
                notesBySource[sourceID] = notes.filter { $0.id != noteID }
                bumpActivity(sourceID)
            }
            return nextWriteEffects
        }
    }

    /// The rows the engine would return for a write to an owner. The fake runs no
    /// Set, Clear or Dismiss rule (the engine's tests pin those): a test seeds the
    /// post-write rows here, and a write with none scripted returns the stored rows.
    var metadataWriteResults: [MetadataOwner: [CatalogMetadataEntry]] = [:]

    private func scriptedMetadataRows(_ owner: MetadataOwner) -> [CatalogMetadataEntry] {
        if let scripted = metadataWriteResults[owner] { metadataByOwner[owner] = scripted }
        return metadataByOwner[owner] ?? []
    }

    private func scriptedMetadataWrite(_ owner: MetadataOwner) -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        let rows = scriptedMetadataRows(owner)
        if owner.level == .source { bumpActivity(owner.id) }
        return (rows, nextWriteEffects)
    }

    func setMetadata(
        projectDir _: String,
        userID _: String,
        owner: MetadataOwner,
        fieldID: String,
        valueText: String,
        mark: CatalogValueMark?
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        return try withState {
            setMetadataCalls.append((owner: owner, fieldID: fieldID, valueText: valueText, mark: mark))
            if let setMetadataError { throw setMetadataError }
            return scriptedMetadataWrite(owner)
        }
    }

    func clearMetadata(
        projectDir _: String, userID _: String, owner: MetadataOwner, fieldID _: String
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        withState { scriptedMetadataWrite(owner) }
    }

    func dismissMetadataSuggestion(
        projectDir _: String,
        userID _: String,
        owner: MetadataOwner,
        fieldID _: String
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        withState { scriptedMetadataWrite(owner) }
    }

    func reorderMetadata(
        projectDir _: String,
        userID _: String,
        owner: MetadataOwner,
        fieldIDs: [String]
    ) async throws -> ([CatalogMetadataEntry], CatalogWriteEffects) {
        return try withState {
            if let reorderMetadataError { throw reorderMetadataError }
            let next = (metadataByOwner[owner] ?? []).reordered(by: fieldIDs)
            metadataByOwner[owner] = next
            if owner.level == .source { bumpActivity(owner.id) }
            return (next, nextWriteEffects)
        }
    }

    func createArtifact(
        projectDir: String,
        userID _: String,
        sourceID: String,
        fileID: String,
        label: String,
        description: String,
        graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (artifact: CatalogArtifact, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects) {
        return try withState {
            createArtifactGraphIDs.append(graphIDs)
            createArtifactMetadata.append(metadata)
            if let createArtifactError { throw createArtifactError }
            let newID = nextArtifactID ?? UUID().uuidString.lowercased()
            nextArtifactID = nil
            let art = CatalogArtifact(
                id: newID,
                ref: "ART-FAKE1",
                sourceID: sourceID,
                fileID: fileID,
                label: label,
                description: description,
                file: nil
            )
            artifactsBySource[sourceID, default: []].append(art)
            bumpActivity(sourceID)
            return (art, scriptedMetadataRows(MetadataOwner(level: .artifact, id: art.id)), nextWriteEffects)
        }
    }

    func updateArtifact(
        projectDir _: String,
        userID _: String,
        artifactID: String,
        label: String,
        description: String,
        graphIDs: [String]?,
        metadata: CatalogMetadataDraft?
    ) async throws -> (artifact: CatalogArtifact, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects) {
        withState {
            updateArtifactCalls += 1
            updateArtifactGraphIDs.append(graphIDs)
            updateArtifactMetadata.append(metadata)
        }
        await updateArtifactHold.wait()
        return try withState {
            if let updateArtifactError { throw updateArtifactError }
            for (sourceID, arts) in artifactsBySource {
                if let idx = arts.firstIndex(where: { $0.id == artifactID }) {
                    var copy = arts
                    copy[idx].label = label
                    copy[idx].description = description
                    artifactsBySource[sourceID] = copy
                    bumpActivity(sourceID)
                    let rows = scriptedMetadataRows(MetadataOwner(level: .artifact, id: artifactID))
                    return (copy[idx], rows, nextWriteEffects)
                }
            }
            throw StoreBoom.boom
        }
    }

    func deleteArtifact(
        projectDir: String, userID _: String, artifactID: String
    ) async throws -> CatalogWriteEffects {
        withState {
            markCatalogSessionHeld(projectDir)
            deleteArtifactCalls += 1
            metadataByOwner[MetadataOwner(level: .artifact, id: artifactID)] = nil
            for (sourceID, arts) in artifactsBySource where arts.contains(where: { $0.id == artifactID }) {
                artifactsBySource[sourceID] = arts.filter { $0.id != artifactID }
                bumpActivity(sourceID)
            }
            for (project, var graphs) in evidenceGraphsByProject {
                for i in graphs.indices {
                    graphs[i].artifactIDs.removeAll { $0 == artifactID }
                }
                evidenceGraphsByProject[project] = graphs
            }
            for (project, var sources) in sourcesByProject {
                for i in sources.indices where sources[i].primaryArtifactID == artifactID {
                    sources[i].primaryArtifactID = ""
                    sources[i].coverMode = "type_icon"
                    sources[i].thumbnailRelPath = ""
                }
                sourcesByProject[project] = sources
            }
            citationsByID = citationsByID.filter { $0.value.artifactID != artifactID }
            return nextWriteEffects
        }
    }

    func listEvidenceGraphs(projectDir: String, sourceID: String?) async throws -> [CatalogEvidenceGraph] {
        try withState {
            listEvidenceGraphsSourceIDs.append(sourceID)
            if let listEvidenceGraphsError { throw listEvidenceGraphsError }
        }
        await listEvidenceGraphsHold.wait()
        return withState {
            markCatalogSessionHeld(projectDir)
            let rows = evidenceGraphsByProject[projectDir] ?? []
            guard let sourceID else { return rows }
            return rows.filter { $0.sourceID == sourceID }
        }
    }

    func createEvidenceGraph(
        projectDir: String,
        userID _: String,
        sourceID: String,
        name: String,
        description: String,
        artifactIDs: [String],
        metadata: CatalogMetadataDraft?
    ) async throws -> (graph: CatalogEvidenceGraph, metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects) {
        try withState {
            createEvidenceGraphCalls += 1
            createEvidenceGraphMetadata.append(metadata)
            if let createEvidenceGraphError { throw createEvidenceGraphError }
            markCatalogSessionHeld(projectDir)
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let graph = appendGraph(
                projectDir: projectDir, sourceID: sourceID, name: trimmed, description: description,
                artifactIDs: artifactIDs
            )
            let owner = MetadataOwner(level: .graph, id: graph.id)
            return (graph, scriptedMetadataRows(owner), nextWriteEffects)
        }
    }

    func updateEvidenceGraph(
        projectDir: String,
        userID _: String,
        graphID: String,
        name: String,
        description: String,
        artifactIDs: [String],
        metadata: CatalogMetadataDraft?
    ) async throws -> (metadata: [CatalogMetadataEntry], effects: CatalogWriteEffects) {
        try withState {
            updateEvidenceGraphCalls += 1
            updateEvidenceGraphMetadata.append(metadata)
            if let updateEvidenceGraphError { throw updateEvidenceGraphError }
            markCatalogSessionHeld(projectDir)
            guard let idx = evidenceGraphsByProject[projectDir]?.firstIndex(where: { $0.id == graphID }) else {
                throw StoreBoom.boom
            }
            evidenceGraphsByProject[projectDir]?[idx].name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            evidenceGraphsByProject[projectDir]?[idx].description = description
            if !artifactIDs.isEmpty {
                evidenceGraphsByProject[projectDir]?[idx].artifactIDs = artifactIDs
            }
            return (scriptedMetadataRows(MetadataOwner(level: .graph, id: graphID)), nextWriteEffects)
        }
    }

    func deleteEvidenceGraph(projectDir: String, userID _: String, graphID: String) async throws -> CatalogWriteEffects {
        try withState {
            markCatalogSessionHeld(projectDir)
            deleteEvidenceGraphCalls += 1
            guard evidenceGraphsByProject[projectDir]?.contains(where: { $0.id == graphID }) == true else {
                throw StoreBoom.boom
            }
            evidenceGraphsByProject[projectDir]?.removeAll { $0.id == graphID }
            return nextWriteEffects
        }
    }

    func getEvidenceGraphUnlinkImpact(
        projectDir: String,
        pairs: [CatalogEvidenceGraphArtifactPair]
    ) async throws -> [CatalogEvidenceGraphUnlinkBlock] {
        try withState {
            getEvidenceGraphUnlinkImpactCalls += 1
            getEvidenceGraphUnlinkImpactPairs.append(contentsOf: pairs)
            if let getEvidenceGraphUnlinkImpactError { throw getEvidenceGraphUnlinkImpactError }
            markCatalogSessionHeld(projectDir)
            return pairs.compactMap { pair in
                unlinkImpactBlocks.first { $0.graphID == pair.graphID && $0.artifactID == pair.artifactID }
            }
        }
    }

    func getSourceMoveImpact(
        projectDir: String,
        seed: CatalogSourceMoveSeed,
        targetSourceID: String?
    ) async throws -> CatalogSourceMoveImpact {
        withState {
            getSourceMoveImpactCalls.append((seed, targetSourceID))
            markCatalogSessionHeld(projectDir)
        }
        await getSourceMoveImpactHold.wait()
        return try withState {
            if let getSourceMoveImpactError { throw getSourceMoveImpactError }
            guard var impact = sourceMoveImpacts[seed.id] else {
                preconditionFailure("no scripted move impact for \(seed.id)")
            }
            if let targetSourceID {
                let target = sourceMoveTargetCredibility[targetSourceID]
                impact.targetCredibilityLabel = target?.label ?? ""
                impact.weighedAsLabel = target?.weighedAs ?? ""
                impact.credibilityDiffers = target?.differs ?? false
            }
            return impact
        }
    }

    func moveToSource(
        projectDir: String,
        userID _: String,
        seed: CatalogSourceMoveSeed,
        targetSourceID: String
    ) async throws -> CatalogSourceMoveResult {
        try await script.enter(CoreMethod.moveToSource, (seed: seed, target: targetSourceID))
        return withState {
            markCatalogSessionHeld(projectDir)
            guard let impact = sourceMoveImpacts[seed.id] else {
                preconditionFailure("no scripted move impact for \(seed.id)")
            }
            let origin = impact.sourceID
            let movingArtifacts = Set(impact.artifacts.map(\.id))
            let moved = (artifactsBySource[origin] ?? []).filter { movingArtifacts.contains($0.id) }
            artifactsBySource[origin]?.removeAll { movingArtifacts.contains($0.id) }
            artifactsBySource[targetSourceID, default: []].append(
                contentsOf: moved.map { art in
                    var copy = art
                    copy.sourceID = targetSourceID
                    return copy
                }
            )
            let movingGraphs = Set(impact.graphs.map(\.id))
            var defaultGraphID: String?
            if var graphs = evidenceGraphsByProject[projectDir] {
                for index in graphs.indices where movingGraphs.contains(graphs[index].id) {
                    graphs[index].sourceID = targetSourceID
                }
                if impact.leavesNoGraph {
                    let newID = "default-\(origin)"
                    graphs.append(
                        CatalogEvidenceGraph(
                            id: newID, ref: "GPH-FAKE1", sourceID: origin, name: "Default", description: "", artifactIDs: []
                        )
                    )
                    defaultGraphID = newID
                }
                evidenceGraphsByProject[projectDir] = graphs
            } else if impact.leavesNoGraph {
                defaultGraphID = "default-\(origin)"
            }
            return CatalogSourceMoveResult(
                artifactIDs: impact.artifacts.map(\.id),
                graphIDs: impact.graphs.map(\.id),
                defaultGraphID: defaultGraphID,
                effects: moveToSourceEffects
            )
        }
    }

    /// What Go's stored-type table gives an image of each media type a test writes: the type, then its
    /// identifiers joined by a space, in Go's order. `TestFakeStoreTypeIdentifiersMatchGo` pins the rows.
    static let imageTypeIdentifierFixtures: [(String, String)] = [
        ("image/bmp", "com.microsoft.bmp"),
        ("image/gif", "com.compuserve.gif"),
        ("image/heic", "public.heic public.heif"),
        ("image/heif", "public.heif public.heic"),
        ("image/jpeg", "public.jpeg"),
        ("image/png", "public.png"),
        ("image/tif", "public.tiff"),
        ("image/tiff", "public.tiff"),
        ("image/webp", "org.webmproject.webp"),
    ]

    static func typeIdentifiers(forMediaType mediaType: String) -> [String] {
        guard let row = imageTypeIdentifierFixtures.first(where: { $0.0 == mediaType }) else { return [] }
        return row.1.split(separator: " ").map(String.init)
    }

    func ingestArtifactFile(
        projectDir: String,
        userID _: String,
        artifactID: String,
        path: String
    ) async throws -> (
        artifact: CatalogArtifact, file: CatalogFileRef, reused: Bool, effects: CatalogWriteEffects,
        thumbnailRefused: Bool
    ) {
        return try withState {
            ingestArtifactFileCalls += 1
            if let ingestArtifactFileError { throw ingestArtifactFileError }
            let filename = URL(fileURLWithPath: path).lastPathComponent
            let ext = URL(fileURLWithPath: path).pathExtension.lowercased()
            let mediaType: String = switch ext {
            case "png": "image/png"
            case "jpg", "jpeg": "image/jpeg"
            case "gif": "image/gif"
            case "webp": "image/webp"
            case "tif", "tiff": "image/tiff"
            case "pdf": "application/pdf"
            case "mp4": "video/mp4"
            case "mov": "video/quicktime"
            case "mp3": "audio/mpeg"
            case "wav": "audio/wav"
            case "txt": "text/plain"
            case "csv": "text/csv"
            case "doc", "docx": "application/msword"
            default: "application/octet-stream"
            }
            let file = CatalogFileRef(
                id: UUID().uuidString.lowercased(),
                relPath: "objects/aa/bb/aabb",
                originalFilename: filename,
                mediaType: mediaType,
                byteSize: 0,
                typeIdentifiers: Self.typeIdentifiers(forMediaType: mediaType)
            )
            for (sourceID, arts) in artifactsBySource {
                if let idx = arts.firstIndex(where: { $0.id == artifactID }) {
                    if !arts[idx].fileID.isEmpty {
                        throw CoreInvokeError.coded(
                            status: 1,
                            code: "artifacts.file_already_attached",
                            kind: .conflict,
                            params: []
                        )
                    }
                    var copy = arts
                    copy[idx].fileID = file.id
                    copy[idx].file = file
                    let image = ["png", "jpg", "jpeg", "gif", "webp", "tif", "tiff"].contains(ext)
                    if image, !ingestArtifactFileThumbnailRefused {
                        copy[idx].thumbnailRelPath = "objects/aa/bb/thumb-\(file.id.prefix(8))"
                    }
                    artifactsBySource[sourceID] = copy
                    bumpActivity(sourceID)
                    return (copy[idx], file, false, nextWriteEffects, image && ingestArtifactFileThumbnailRefused)
                }
            }
            throw StoreBoom.boom
        }
    }

    func listSourceCredibilityGrades(projectDir: String) async throws -> [CatalogCredibilityGrade] {
        return withState {
            if let grades = credibilityGradesByProject[projectDir], !grades.isEmpty {
                return grades
            }
            return [
                CatalogCredibilityGrade(id: "g-low", key: "low_trust", origin: CatalogOrigin.provenencia, label: "Low trust", sortOrder: 1),
                CatalogCredibilityGrade(id: "g-std", key: "standard", origin: CatalogOrigin.provenencia, label: "Standard", sortOrder: 2),
                CatalogCredibilityGrade(id: "g-high", key: "high_trust", origin: CatalogOrigin.provenencia, label: "High trust", sortOrder: 3),
            ]
        }
    }

    func upsertSourceCredibilityAssessment(
        projectDir: String,
        userID _: String,
        sourceID: String,
        gradeID: String,
        argument: String
    ) async throws -> (CatalogCredibilityAssessment, CatalogWriteEffects) {
        await upsertSourceCredibilityHold.wait()
        let grades = try await listSourceCredibilityGrades(projectDir: projectDir)
        let grade = grades.first { $0.id == gradeID } ?? grades[1]
        return withState {
            let assessment = CatalogCredibilityAssessment(
                id: credibilityBySource[sourceID]?.id ?? UUID().uuidString.lowercased(),
                sourceID: sourceID,
                gradeID: grade.id,
                gradeKey: grade.key,
                gradeLabel: grade.label,
                argument: argument
            )
            credibilityBySource[sourceID] = assessment
            bumpActivity(sourceID); return (assessment, nextWriteEffects)
        }
    }

    func listSourceTypes(projectDir: String) async throws -> [CatalogSourceType] {
        return withState {
            markCatalogSessionHeld(projectDir)
            return (sourceTypesByProject[projectDir] ?? []).map(withSuggestedFieldCount)
        }
    }

    /// The engine derives this column in its list query; the fake replays the scripted count.
    private func withSuggestedFieldCount(_ type: CatalogSourceType) -> CatalogSourceType {
        var copy = type
        copy.suggestedFieldCount = suggestedFieldCount(typeID: type.id)
        return copy
    }

    private func suggestedFieldCount(typeID: String) -> Int {
        suggestedFieldCounts[typeID] ?? 0
    }

    func createSourceType(
        projectDir: String,
        userID _: String,
        label: String,
        description: String,
        iconKey: String
    ) async throws -> (CatalogSourceType, CatalogWriteEffects) {
        return try withState {
            if let createSourceTypeError { throw createSourceTypeError }
            let key = FieldSlug.kebab(label)
            if key.isEmpty {
                throw StoreBoom.boom
            }
            if (sourceTypesByProject[projectDir] ?? []).contains(where: { $0.origin == CatalogOrigin.user && $0.key == key }) {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "sourcetypes.duplicate_key",
                    kind: .conflict,
                    params: [key]
                )
            }
            let resolvedIcon = iconKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? PVMarkKey.defaultTypeMark.rawValue
                : iconKey
            let type = CatalogSourceType(
                id: UUID().uuidString.lowercased(),
                key: key,
                origin: "user",
                label: label,
                description: description,
                iconKey: resolvedIcon
            )
            sourceTypesByProject[projectDir, default: []].append(type)
            return (type, nextWriteEffects)
        }
    }

    func copySourceType(
        projectDir: String,
        userID: String,
        typeID: String,
        label: String,
        copyIcon: Bool,
        copyDescription: Bool,
        copyFormats: Bool,
        copySuggestions: Bool
    ) async throws -> (CatalogSourceType, CatalogWriteEffects) {
        return try withState {
            copySourceTypeCalls.append(CopySourceTypeCall(
                projectDir: projectDir,
                userID: userID,
                typeID: typeID,
                label: label,
                copyIcon: copyIcon,
                copyDescription: copyDescription,
                copyFormats: copyFormats,
                copySuggestions: copySuggestions
            ))
            if let copySourceTypeError { throw copySourceTypeError }
            guard let copySourceTypeResult else { throw StoreBoom.boom }
            return copySourceTypeResult
        }
    }

    func citationFormats(projectDir _: String, typeID: String) async throws -> CatalogCitationFormatsReply {
        return try withState {
            if let citationFormatsError { throw citationFormatsError }
            return citationFormatsByType[typeID]
                ?? CatalogCitationFormatsReply(
                    formats: CatalogCitationFormats(typeID: typeID, full: "", short: "", list: ""))
        }
    }

    func getProvenanceRecords(projectDir: String, request: CatalogProvenanceRequest) async throws
        -> CatalogProvenanceSheetRead
    {
        try await script.enter(CoreMethod.getProvenanceRecords, request)
        return withState {
            markCatalogSessionHeld(projectDir)
            return provenanceRecordsReplies[request] ?? CatalogProvenanceSheetRead()
        }
    }

    func renderCitationPreview(
        projectDir _: String,
        form: CitationForm,
        format: String?,
        fieldChoices: [String: String],
        sourceID: String?
    ) async throws -> CatalogCitationPreview {
        await previewHold.wait()
        return try withState {
            previewCalls.append(RenderCitationPreviewCall(
                form: form, format: format, fieldChoices: fieldChoices, sourceID: sourceID))
            if let previewError { throw previewError }
            return previewReplies[form] ?? CatalogCitationPreview()
        }
    }

    func citationPlaceholders(projectDir _: String, form: CitationForm) async throws -> [CatalogCitationPlaceholder] {
        return withState { placeholdersByForm[form] ?? [] }
    }

    func updateSourceType(
        projectDir: String,
        userID _: String,
        typeID: String,
        label: String,
        description: String,
        iconKey: String,
        formats: CatalogCitationFormats?
    ) async throws -> (CatalogSourceType, CatalogCitationFormatsReply?, CatalogWriteEffects) {
        await updateSourceTypeHold.wait()
        let result: (CatalogSourceType, CatalogCitationFormatsReply?, CatalogWriteEffects) = try withState {
            updateSourceTypeCalls.append(UpdateSourceTypeCall(
                typeID: typeID, label: label, description: description, iconKey: iconKey, formats: formats))
            var list = sourceTypesByProject[projectDir] ?? []
            guard let idx = list.firstIndex(where: { $0.id == typeID }) else {
                throw StoreBoom.boom
            }
            guard list[idx].origin == CatalogOrigin.user || list[idx].origin == CatalogOrigin.provenencia else {
                throw StoreBoom.boom
            }
            if formats != nil, let refused = updateSourceTypeFormatsReply {
                // A refused write saves nothing, the details included.
                return (withSuggestedFieldCount(list[idx]), refused, .empty)
            }
            list[idx].label = label
            list[idx].description = description
            let trimmed = iconKey.trimmingCharacters(in: .whitespacesAndNewlines)
            list[idx].iconKey = trimmed.isEmpty ? PVMarkKey.defaultTypeMark.rawValue : trimmed
            sourceTypesByProject[projectDir] = list
            var reply: CatalogCitationFormatsReply?
            if let formats {
                reply = CatalogCitationFormatsReply(formats: formats)
                citationFormatsByType[typeID] = reply
            }
            return (withSuggestedFieldCount(list[idx]), reply, nextWriteEffects)
        }
        // After the write, so a scripted failure is a write that saved while its call failed.
        try await script.enter(CoreMethod.updateSourceType, typeID)
        return result
    }

    func deleteSourceType(
        projectDir: String,
        userID _: String,
        typeID: String
    ) async throws -> CatalogWriteEffects {
        return try withState {
            var list = sourceTypesByProject[projectDir] ?? []
            guard let idx = list.firstIndex(where: { $0.id == typeID }) else {
                throw StoreBoom.boom
            }
            let type = list[idx]
            if CatalogOrigin.isPlugin(type.origin) {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "sourcetypes.origin_locked",
                    kind: .conflict,
                    params: []
                )
            }
            let inbound = (sourcesByProject[projectDir] ?? []).filter { $0.sourceTypeID == typeID }
            if !inbound.isEmpty || type.usedBy > 0 {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "sourcetypes.in_use",
                    kind: .conflict,
                    params: []
                )
            }
            list.remove(at: idx)
            sourceTypesByProject[projectDir] = list
            // Suggestion joins cascade; the fields they named do not.
            suggestionsByType[typeID] = nil
            return nextWriteEffects
        }
    }

    func listTypeSuggestions(projectDir _: String, typeID: String) async throws
        -> [CatalogTypeSuggestion]
    {
        return try withState {
            listTypeSuggestionsTypeIDs.append(typeID)
            if let listTypeSuggestionsError { throw listTypeSuggestionsError }
            return suggestionsByType[typeID] ?? []
        }
    }

    func assignTypeField(
        projectDir: String,
        typeID: String,
        fieldID: String
    ) async throws -> CatalogTypeSuggestionEdit {
        await assignTypeFieldHold.wait()
        return try withState {
            if let assignTypeFieldError { throw assignTypeFieldError }
            guard let field = (fieldsByProject[projectDir] ?? []).first(where: { $0.id == fieldID }) else {
                throw StoreBoom.boom
            }
            var list = suggestionsByType[typeID] ?? []
            // Assigning a field the type already suggests leaves its place alone.
            if !list.contains(where: { $0.field.id == fieldID }) {
                list.append(CatalogTypeSuggestion(field: field, sortOrder: (list.last?.sortOrder ?? -1) + 1))
                suggestionsByType[typeID] = list
            }
            return CatalogTypeSuggestionEdit(
                suggestions: list, suggestedFieldCount: suggestedFieldCount(typeID: typeID)
            )
        }
    }

    func removeTypeField(
        projectDir _: String,
        typeID: String,
        fieldID: String
    ) async throws -> CatalogTypeSuggestionEdit {
        return try withState {
            if let removeTypeFieldError { throw removeTypeFieldError }
            let list = (suggestionsByType[typeID] ?? []).filter { $0.field.id != fieldID }
            suggestionsByType[typeID] = list
            return CatalogTypeSuggestionEdit(
                suggestions: list, suggestedFieldCount: suggestedFieldCount(typeID: typeID)
            )
        }
    }

    func listMetadataFields(projectDir: String) async throws -> [CatalogMetadataField] {
        try await script.enter(CoreMethod.listMetadataFields, projectDir)
        return withState {
            markCatalogSessionHeld(projectDir)
            return fieldsByProject[projectDir] ?? []
        }
    }

    func createMetadataField(
        projectDir: String,
        userID _: String,
        label: String,
        dataType: String,
        description: String,
        unknownText: String
    ) async throws -> (CatalogMetadataField, CatalogWriteEffects) {
        return try withState {
            let key = FieldSlug.kebab(label)
            if key.isEmpty {
                throw StoreBoom.boom
            }
            if (fieldsByProject[projectDir] ?? []).contains(where: { $0.origin == CatalogOrigin.user && $0.key == key }) {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "metadatafields.duplicate_key",
                    kind: .conflict,
                    params: [key]
                )
            }
            let field = CatalogMetadataField(
                id: UUID().uuidString.lowercased(),
                key: key,
                origin: "user",
                label: label,
                dataType: dataType,
                description: description,
                unknownText: unknownText
            )
            fieldsByProject[projectDir, default: []].append(field)
            return (field, nextWriteEffects)
        }
    }

    func updateMetadataField(
        projectDir: String,
        userID _: String,
        fieldID: String,
        label: String,
        dataType: String,
        description: String,
        unknownText: String
    ) async throws -> (CatalogMetadataField, CatalogWriteEffects) {
        try await script.enter(CoreMethod.updateMetadataField, fieldID)
        return try withState {
            var list = fieldsByProject[projectDir] ?? []
            guard let idx = list.firstIndex(where: { $0.id == fieldID }) else {
                throw StoreBoom.boom
            }
            guard list[idx].origin == CatalogOrigin.user || list[idx].origin == CatalogOrigin.provenencia else {
                throw StoreBoom.boom
            }
            guard list[idx].dataType == dataType else {
                throw StoreBoom.boom
            }
            list[idx].label = label
            list[idx].description = description
            list[idx].unknownText = unknownText
            fieldsByProject[projectDir] = list
            return (list[idx], nextWriteEffects)
        }
    }

    func deleteMetadataField(
        projectDir: String,
        userID _: String,
        fieldID: String
    ) async throws -> CatalogWriteEffects {
        return try withState {
            var list = fieldsByProject[projectDir] ?? []
            guard let idx = list.firstIndex(where: { $0.id == fieldID }) else {
                throw StoreBoom.boom
            }
            let field = list[idx]
            if CatalogOrigin.isPlugin(field.origin) {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "metadatafields.origin_locked",
                    kind: .conflict,
                    params: []
                )
            }
            let inbound = sourcesHoldingField(projectDir: projectDir, fieldID: fieldID)
            if !inbound.isEmpty || field.usedBy > 0 {
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "metadatafields.in_use",
                    kind: .conflict,
                    params: []
                )
            }
            list.remove(at: idx)
            fieldsByProject[projectDir] = list
            return nextWriteEffects
        }
    }

    func workspaceNavCounts(projectDir: String) async throws -> WorkspaceNavCounts {
        let counts: WorkspaceNavCounts = try withState {
            markCatalogSessionHeld(projectDir)
            if let workspaceNavCountsError { throw workspaceNavCountsError }
            var conclusions: [WorkspaceSection: Int] = [:]
            for section in WorkspaceSection.allCases {
                guard let kind = section.primaryKind, !workspaceNavSectionsDropped.contains(section) else { continue }
                conclusions[section] = Self.handleCount(membershipBySubject, kind: kind.rawValue)
            }
            return WorkspaceNavCounts(sources: (sourcesByProject[projectDir] ?? []).count, conclusions: conclusions)
        }
        await workspaceNavCountsHold.wait()
        return counts
    }

    func nameFormat(projectDir: String) async throws -> NameFormatOrders {
        withState {
            markCatalogSessionHeld(projectDir)
            return NameFormatOrders()
        }
    }

    /// Seeded hits in seeded order for the requested kinds; ranks nothing (`.cursor/rules/swift-tests.mdc`).
    func searchCatalog(
        projectDir: String,
        query: String,
        location _: WorkspaceLocation?,
        kinds: [String]
    ) async throws -> [CatalogSearchHit] {
        try withState {
            if let searchCatalogError { throw searchCatalogError }
            markCatalogSessionHeld(projectDir)
            guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
            guard !kinds.isEmpty else { return seededSearchHits }
            // An unknown requested kind matches nothing, as in Go.
            let wanted = Set(kinds.compactMap(CatalogSearchKind.init(rawValue:)))
            return seededSearchHits.filter { $0.searchKind.map(wanted.contains) ?? false }
        }
    }

    func createSubject(
        projectDir: String,
        userID _: String,
        graphID: String,
        subjectTypeID: String,
        label: String,
        description: String,
        placement: CatalogGridCell?
    ) async throws -> (CatalogSubject, CatalogWriteEffects) {
        return try withState {
            recordedCalls.append("createSubject typeID=\(subjectTypeID) placement=\(placement.map { "\($0.gridX),\($0.gridY)" } ?? "nil")")
            markCatalogSessionHeld(projectDir)
            guard let sourceID = sourceOfGraph(graphID) else {
                throw CoreInvokeError.coded(status: 1, code: "subjects.invalid", kind: .user, params: [])
            }
            let subject = CatalogSubject(
                id: UUID().uuidString.lowercased(),
                ref: "CPR-FAKE1",
                sourceID: sourceID,
                subjectTypeID: subjectTypeID,
                label: label,
                description: description
            )
            subjectsByGraph[graphID, default: []].append(subject)
            bumpActivity(sourceID)
            if let placement {
                subjectPositionsBySubject[subject.id] = CatalogSubjectPosition(
                    subjectID: subject.id,
                    gridX: placement.gridX,
                    gridY: placement.gridY
                )
            }
            return (subject, nextWriteEffects)
        }
    }

    func updateSubject(
        projectDir: String,
        userID _: String,
        subjectID: String,
        label: String,
        description: String
    ) async throws -> (CatalogSubject, CatalogWriteEffects) {
        return try withState {
            recordedCalls.append("updateSubject id=\(subjectID) label=\(label)")
            markCatalogSessionHeld(projectDir)
            for (graphID, var list) in subjectsByGraph {
                guard let idx = list.firstIndex(where: { $0.id == subjectID }) else { continue }
                list[idx].label = label
                list[idx].description = description
                subjectsByGraph[graphID] = list
                bumpActivity(sourceOfGraph(graphID))
                return (list[idx], nextWriteEffects)
            }
            throw StoreBoom.boom
        }
    }

    /// Seeds a promotion: writes the Subject's membership and accepted claim the way a Done leaves them,
    /// on a new handle of its type when `entityID` is `nil`, else joined to that existing handle. Off the
    /// protocol and with no refusals: a test asks for this state, and a Subject, type or handle the fake
    /// does not hold is a test bug. `pageSection` is the section the engine's location puts the handle's
    /// page in; nil leaves the membership with no location. Records no call.
    @discardableResult
    func seedPromotion(
        projectDir: String,
        subjectID: String,
        entityID: String? = nil,
        pageSection: WorkspaceSection? = nil
    ) -> (entity: CatalogCanonicalEntity, claim: CatalogIdentityClaim) {
        withState {
            markCatalogSessionHeld(projectDir)
            guard let subject = subjectsByGraph.values.flatMap({ $0 }).first(where: { $0.id == subjectID }),
                  let type = subjectTypesByProject[projectDir]?.first(where: { $0.id == subject.subjectTypeID })
            else {
                preconditionFailure("seedPromotion: the fake holds no Subject \(subjectID) with a type")
            }
            var existing: CatalogCanonicalEntity?
            if let entityID {
                guard let found = membershipBySubject.values.first(where: { $0.entity.id == entityID })?.entity else {
                    preconditionFailure("seedPromotion: the fake holds no handle \(entityID)")
                }
                existing = found
            }
            return seedPromotionLocked(subjectID: subjectID, type: type, entity: existing, pageSection: pageSection)
        }
    }

    /// The fake's one membership writer: mints a handle of `type` when `existing` is `nil`, else joins
    /// `existing`, then writes the accepted claim and the membership. Call inside `withState`.
    private func seedPromotionLocked(
        subjectID: String,
        type: CatalogSubjectType,
        entity existing: CatalogCanonicalEntity?,
        pageSection: WorkspaceSection? = nil
    ) -> (entity: CatalogCanonicalEntity, claim: CatalogIdentityClaim) {
        let entity = existing ?? CatalogCanonicalEntity(
            id: UUID().uuidString.lowercased(),
            ref: "\(type.refPrefix)-FAKE\(membershipBySubject.count + 1)",
            subjectTypeID: type.id,
            label: ""
        )
        let claim = CatalogIdentityClaim(
            id: UUID().uuidString.lowercased(),
            subjectID: subjectID,
            entityID: entity.id,
            status: "accepted"
        )
        membershipBySubject[subjectID] = CatalogSubjectMembership(
            subjectID: subjectID,
            claimID: claim.id,
            entity: entity,
            kind: type.key,
            location: pageSection.map { WorkspaceLocation(section: $0, entityId: entity.id, ref: entity.ref) }
        )
        claimBySubject[subjectID] = claim
        return (entity, claim)
    }

    func getUnpromoteImpact(projectDir: String, subjectID: String) async throws -> CatalogUnpromoteImpact {
        withState {
            markCatalogSessionHeld(projectDir)
            getUnpromoteImpactCalls += 1
        }
        await getUnpromoteImpactHold.wait()
        return try withState {
            if let getUnpromoteImpactError { throw getUnpromoteImpactError }
            return unpromoteImpactBySubject[subjectID]
                ?? CatalogUnpromoteImpact(deletes: nil, unpromotedBridgeSubjectIDs: [])
        }
    }

    /// Removes the Subject's promotion, and the promotion of every Subject on its Source that has a membership
    /// and an Observation naming it as its value (the engine's rule for bridge ends).
    func unpromoteSubject(
        projectDir: String,
        userID _: String,
        subjectID: String
    ) async throws -> CatalogWriteEffects {
        withState {
            markCatalogSessionHeld(projectDir)
            recordedCalls.append("unpromoteSubject id=\(subjectID)")
        }
        await unpromoteSubjectHold.wait()
        return try withState {
            if let unpromoteSubjectError { throw unpromoteSubjectError }
            guard let graphID = graphOfSubject(subjectID) else {
                throw CoreInvokeError.coded(status: 1, code: "promote.invalid", kind: .user, params: [])
            }
            guard membershipBySubject[subjectID] != nil else { return nextWriteEffects }
            let ends = (observationsByGraph[graphID] ?? [])
                .filter { $0.valueSubjectID == subjectID }
                .map(\.subjectID)
            var removed: [String] = []
            for id in [subjectID] + ends {
                guard let membership = membershipBySubject[id] else { continue }
                removed.append(membership.entity.id)
                membershipBySubject[id] = nil
                claimBySubject[id] = nil
            }
            return nextWriteEffects
        }
    }

    /// Records the call and reports effects only; Go owns the lead rule, so seeded details do not change.
    func setPreferredLikeness(
        projectDir: String,
        userID _: String,
        entityID: String,
        observationID: String
    ) async throws -> CatalogWriteEffects {
        try withState {
            markCatalogSessionHeld(projectDir)
            recordedCalls.append("setPreferredLikeness entity=\(entityID) observation=\(observationID)")
            if let setPreferredLikenessError { throw setPreferredLikenessError }
            return nextWriteEffects
        }
    }

    /// Records the call and stores the label as sent on a seeded detail: the engine owns the trim.
    func setResearchLabel(
        projectDir: String,
        userID _: String,
        entityID: String,
        label: String
    ) async throws -> CatalogWriteEffects {
        try withState {
            markCatalogSessionHeld(projectDir)
            recordedCalls.append("setResearchLabel entity=\(entityID) label=\(label)")
            if let setResearchLabelError { throw setResearchLabelError }
            seededConclusionDetails[entityID]?.entity.label = label
            return nextWriteEffects
        }
    }

    /// Stub graph-alignment proposal: every unpromoted primary Subject is Skip;
    /// already-promoted Subjects are Target handle with their membership.
    func proposePromoteGraphAlignment(
        projectDir: String,
        graphID: String,
        fixed: [CatalogPromoteGraphAlignmentFixed],
        onlySubjectID: String?
    ) async throws -> CatalogPromoteGraphAlignmentProposal {
        let claimed: CatalogPromoteGraphAlignmentProposal? = withState {
            markCatalogSessionHeld(projectDir)
            lastPromoteFixed = fixed
            lastPromoteOnlySubjectID = onlySubjectID
            recordedCalls.append("proposePromoteGraphAlignment graph=\(graphID)")
            guard !promoteProposals.isEmpty else { return nil }
            let next = promoteProposals.count > 1 ? promoteProposals.removeFirst() : promoteProposals[0]
            return CatalogPromoteGraphAlignmentProposal(
                revision: nextAuditRevision - 1, rows: next.rows, connections: next.connections
            )
        }
        await proposePromoteGraphAlignmentHold.wait()
        return try withState {
            markCatalogSessionHeld(projectDir)
            if let proposePromoteGraphAlignmentError { throw proposePromoteGraphAlignmentError }
            if let proposal = claimed { return proposal }
            return buildPromoteProposal(projectDir: projectDir, graphID: graphID, fixed: fixed)
        }
    }

    private func buildPromoteProposal(
        projectDir: String,
        graphID: String,
        fixed: [CatalogPromoteGraphAlignmentFixed]
    ) -> CatalogPromoteGraphAlignmentProposal {
            if !promoteProposals.isEmpty {
                let next = promoteProposals.count > 1 ? promoteProposals.removeFirst() : promoteProposals[0]
                return CatalogPromoteGraphAlignmentProposal(
                    revision: nextAuditRevision - 1, rows: next.rows, connections: next.connections
                )
            }
            let fixedBySubject = Dictionary(uniqueKeysWithValues: fixed.map { ($0.subjectID, $0.handleID) })
            let subjects = subjectsByGraph[graphID] ?? []
            let types = Dictionary(uniqueKeysWithValues: (subjectTypesByProject[projectDir] ?? []).map { ($0.id, $0) })
            let rows = subjects.compactMap { subject -> CatalogPromoteGraphAlignmentRow? in
                guard let type = types[subject.subjectTypeID],
                      Self.primaryTypeKeys.contains(type.key)
                else { return nil }
                if let membership = membershipBySubject[subject.id] {
                    return CatalogPromoteGraphAlignmentRow(
                        subjectID: subject.id,
                        kind: type.key,
                        target: .handle,
                        handleID: membership.entity.id,
                        handleRef: membership.entity.ref,
                        alternatives: [],
                        conflictWithFixed: false,
                        possibleDuplicate: false
                    )
                }
                if let handleID = fixedBySubject[subject.id],
                   let entity = membershipBySubject.values.first(where: { $0.entity.id == handleID })?.entity
                {
                    return CatalogPromoteGraphAlignmentRow(
                        subjectID: subject.id,
                        kind: type.key,
                        target: .handle,
                        handleID: entity.id,
                        handleRef: entity.ref,
                        alternatives: [],
                        conflictWithFixed: false,
                        possibleDuplicate: false
                    )
                }
                return CatalogPromoteGraphAlignmentRow(
                    subjectID: subject.id,
                    kind: type.key,
                    target: .unplaced,
                    handleID: "",
                    handleRef: "",
                    alternatives: [],
                    conflictWithFixed: false,
                    possibleDuplicate: false
                )
            }
            return CatalogPromoteGraphAlignmentProposal(revision: nextAuditRevision - 1, rows: rows, connections: [])
    }

    /// Promotes what it is sent. The rules that refuse a row are Go's (`promotealign.Apply`); the fake
    /// leaves a row it cannot place as it is, and refuses only a stale revision.
    func applyPromoteGraphAlignment(
        projectDir: String,
        userID _: String,
        graphID: String,
        seenRevision: Int64,
        rows batch: [CatalogPromoteBatchRow]
    ) async throws -> CatalogWriteEffects {
        await applyPromoteGraphAlignmentHold.wait()
        return try withState {
            markCatalogSessionHeld(projectDir)
            let rows = batch.map(\.fixed)
            recordedCalls.append("applyPromoteGraphAlignment graph=\(graphID) rows=\(rows.count)")
            lastPromoteBatch = batch
            if let applyPromoteGraphAlignmentError { throw applyPromoteGraphAlignmentError }
            guard seenRevision == nextAuditRevision - 1 else {
                throw CoreInvokeError.coded(status: 1, code: "promote.stale", kind: .conflict, params: [])
            }
            var written = 0
            for row in rows where row.target == .handle || row.target == .new {
                guard membershipBySubject[row.subjectID] == nil,
                      let subject = (subjectsByGraph[graphID] ?? []).first(where: { $0.id == row.subjectID }),
                      let type = subjectTypesByProject[projectDir]?.first(where: { $0.id == subject.subjectTypeID }),
                      Self.primaryTypeKeys.contains(type.key)
                else { continue }
                var existing: CatalogCanonicalEntity?
                if row.target == .handle {
                    guard let found = membershipBySubject.values.first(where: { $0.entity.id == row.handleID })?.entity,
                          found.subjectTypeID == type.id
                    else { continue }
                    existing = found
                }
                _ = seedPromotionLocked(subjectID: subject.id, type: type, entity: existing)
                written += 1
            }
            if written > 0 { nextAuditRevision += 1 }
            return nextWriteEffects
        }
    }

    func listEvidenceGraphEventTitles(projectDir: String, graphID: String) async throws -> [String: CatalogSourceEventTitle] {
        withState {
            markCatalogSessionHeld(projectDir)
            return eventTitlesByGraph[graphID] ?? [:]
        }
    }

    func listSubjectMemberships(projectDir: String, graphID: String) async throws -> [CatalogSubjectMembership] {
        try await script.enter(CoreMethod.listSubjectMemberships, graphID)
        // Reads do not append to `recordedCalls`: graph reads run as parallel
        // `async let`s beside position writes that log their calls.
        return withState {
            markCatalogSessionHeld(projectDir)
            return (subjectsByGraph[graphID] ?? []).compactMap { membershipBySubject[$0.id] }
        }
    }

    private static func handleCount(_ memberships: [String: CatalogSubjectMembership], kind: String) -> Int {
        Set(memberships.values.filter { $0.kind == kind }.map(\.entity.id)).count
    }

    func listConclusionSummaries(
        projectDir: String,
        kind: EvidencePrimaryKind,
        entityIDs: [String]?
    ) async throws -> [CatalogConclusionSummary] {
        try await script.enter(CoreMethod.listConclusionSummaries, (kind: kind, ids: entityIDs))
        // A read: no `recordedCalls`.
        return withState {
            markCatalogSessionHeld(projectDir)
            return Self.filtered(seededConclusionSummaries[kind] ?? [], to: entityIDs)
        }
    }

    /// The rows of a whole read whose id is in `ids`, in the whole read's order; nil keeps them all.
    private static func filtered<Row: Identifiable>(_ rows: [Row], to ids: [String]?) -> [Row] where Row.ID == String {
        guard let ids else { return rows }
        let wanted = Set(ids)
        return rows.filter { wanted.contains($0.id) }
    }

    /// The seeded answer for `entityID`, or the engine's not-found for an id no test seeded.
    /// Call inside `withState`.
    private func seededRead<Value>(_ seeds: [String: Value], entityID: String) throws -> Value {
        guard let seeded = seeds[entityID] else { throw Self.conclusionNotFound }
        return seeded
    }

    func listPersonClaims(projectDir: String, entityID: String) async throws -> CatalogPersonClaims {
        try await script.enter(CoreMethod.listPersonClaims, entityID)
        // A read: no `recordedCalls`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            return CatalogPersonClaims(groups: try seededRead(seededPersonClaims, entityID: entityID))
        }
    }

    func getPersonFamily(projectDir: String, entityID: String) async throws -> CatalogPersonFamily {
        try await script.enter(CoreMethod.getPersonFamily, entityID)
        // A read: no `recordedCalls`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            return try seededRead(seededPersonFamilies, entityID: entityID)
        }
    }

    func getPersonRecordLinks(projectDir: String, entityID: String) async throws -> CatalogPersonRecordLinks {
        try await script.enter(CoreMethod.getPersonRecordLinks, entityID)
        // A read: no `recordedCalls`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            return try seededRead(seededPersonRecordLinks, entityID: entityID)
        }
    }

    func listPersonEvents(projectDir: String, entityID: String) async throws -> CatalogPersonTimeline {
        try await script.enter(CoreMethod.listPersonEvents, entityID)
        // A read: no `recordedCalls`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            return try seededRead(seededPersonEvents, entityID: entityID)
        }
    }

    func getConclusionDetail(projectDir: String, entityID: String) async throws -> CatalogConclusionDetail {
        try await script.enter(CoreMethod.getConclusionDetail, entityID)
        // A read: no `recordedCalls`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            return try seededRead(seededConclusionDetails, entityID: entityID)
        }
    }

    func deleteSubject(
        projectDir: String, userID _: String, subjectID: String
    ) async throws -> CatalogWriteEffects {
        try withState {
            markCatalogSessionHeld(projectDir)
            recordedCalls.append("deleteSubject id=\(subjectID)")
            let report = subjectDeleteImpact(projectDir: projectDir, id: subjectID)
            if !report.allowed {
                if report.gate == .notFound {
                    throw StoreBoom.boom
                }
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "subjects.in_use",
                    kind: .conflict,
                    params: []
                )
            }
            for (graphID, list) in observationsByGraph {
                let kept = list.filter { observation in
                    guard observation.subjectID == subjectID else { return true }
                    return !isConnectionFacet(observation, projectDir: projectDir)
                }
                for observation in list where !kept.contains(where: { $0.id == observation.id }) {
                    edgeObservationIDs.remove(observation.id)
                }
                observationsByGraph[graphID] = kept
            }
            for (graphID, var list) in subjectsByGraph {
                guard let idx = list.firstIndex(where: { $0.id == subjectID }) else { continue }
                list.remove(at: idx)
                subjectsByGraph[graphID] = list
                bumpActivity(sourceOfGraph(graphID))
                subjectPositionsBySubject[subjectID] = nil
                membershipBySubject[subjectID] = nil
                return nextWriteEffects
            }
            throw StoreBoom.boom
        }
    }

    func listSubjects(projectDir: String, graphID: String) async throws -> [CatalogSubject] {
        return try withState {
            listSubjectsGraphIDs.append(graphID)
            markCatalogSessionHeld(projectDir)
            if let listSubjectsError {
                throw listSubjectsError
            }
            return subjectsByGraph[graphID] ?? []
        }
    }

    func setSubjectPosition(
        projectDir: String,
        subjectID: String,
        gridX: Int64,
        gridY: Int64
    ) async throws -> CatalogSubjectPosition {
        let error: Error? = withState {
            markCatalogSessionHeld(projectDir)
            recordedCalls.append("setSubjectPosition subjectID=\(subjectID) \(gridX),\(gridY)")
            let scripted: Error?
            if setSubjectPositionCallIndex < setSubjectPositionErrors.count {
                scripted = setSubjectPositionErrors[setSubjectPositionCallIndex]
            } else {
                scripted = setSubjectPositionError
            }
            setSubjectPositionCallIndex += 1
            return scripted
        }
        await setSubjectPositionHold.wait()
        if let error { throw error }
        let position = CatalogSubjectPosition(subjectID: subjectID, gridX: gridX, gridY: gridY)
        withState {
            subjectPositionsBySubject[subjectID] = position
        }
        return position
    }

    func listSubjectPositions(projectDir: String, graphID: String) async throws -> [CatalogSubjectPosition] {
        if let listSubjectPositionsError { throw listSubjectPositionsError }
        await listSubjectPositionsHold.wait()
        let rows = withState {
            markCatalogSessionHeld(projectDir)
            let subjects = subjectsByGraph[graphID] ?? []
            return subjects.compactMap { subjectPositionsBySubject[$0.id] }
                .sorted {
                    if $0.gridY != $1.gridY { return $0.gridY < $1.gridY }
                    if $0.gridX != $1.gridX { return $0.gridX < $1.gridX }
                    return $0.subjectID < $1.subjectID
                }
        }
        return rows
    }

    func createProperty(
        projectDir: String,
        userID _: String,
        label: String,
        valueType: String,
        description: String,
        cardinality: String,
        subjectTypeIDs: [String]
    ) async throws -> (CatalogProperty, CatalogWriteEffects) {
        try await script.enter(
            CoreMethod.createProperty,
            FakeCreatePropertyCall(label: label, subjectTypeIDs: subjectTypeIDs)
        )
        return try withState {
            markCatalogSessionHeld(projectDir)
            let key = FieldSlug.kebab(label)
            if key.isEmpty {
                throw StoreBoom.boom
            }
            let stored = cardinality.isEmpty ? PropertyCardinality.single.rawValue : cardinality
            guard stored == PropertyCardinality.single.rawValue
                || stored == PropertyCardinality.multiple.rawValue else {
                throw CoreInvokeError.coded(status: 1, code: "properties.invalid", kind: .user, params: [])
            }
            let property = CatalogProperty(
                id: UUID().uuidString.lowercased(),
                key: key,
                origin: "user",
                label: label,
                description: description,
                valueType: valueType,
                cardinality: stored
            )
            propertiesByProject[projectDir, default: []].append(property)
            for typeID in subjectTypeIDs {
                appendBinding(typeID: typeID, propertyID: property.id, projectDir: projectDir)
            }
            return (property, nextWriteEffects)
        }
    }

    func updateProperty(
        projectDir: String,
        userID _: String,
        propertyID: String,
        label: String,
        valueType _: String,
        description: String,
        cardinality: String
    ) async throws -> (CatalogProperty, CatalogWriteEffects) {
        return try withState {
            markCatalogSessionHeld(projectDir)
            guard var list = propertiesByProject[projectDir],
                  let idx = list.firstIndex(where: { $0.id == propertyID })
            else {
                throw CoreInvokeError.coded(status: 1, code: "properties.invalid", kind: .user, params: [])
            }
            if CatalogOrigin.isPlugin(list[idx].origin) {
                throw CoreInvokeError.coded(status: 1, code: "properties.invalid", kind: .user, params: [])
            }
            if list[idx].origin != "user" && cardinality != list[idx].cardinality {
                throw CoreInvokeError.coded(status: 1, code: "properties.invalid", kind: .user, params: [])
            }
            list[idx].label = label
            list[idx].description = description
            if !cardinality.isEmpty {
                list[idx].cardinality = cardinality
            }
            propertiesByProject[projectDir] = list
            return (list[idx], nextWriteEffects)
        }
    }

    func deleteProperty(projectDir: String, userID _: String, propertyID: String) async throws -> CatalogWriteEffects {
        try await script.enter(CoreMethod.deleteProperty, propertyID)
        // The engine refuses a Property its origin locks or Observations and terms hold; a test that
        // needs a refusal scripts it with `script.fail`.
        return try withState {
            markCatalogSessionHeld(projectDir)
            guard (propertiesByProject[projectDir] ?? []).contains(where: { $0.id == propertyID }) else {
                throw CoreInvokeError.coded(status: 1, code: "properties.invalid", kind: .user, params: [])
            }
            propertiesByProject[projectDir]?.removeAll { $0.id == propertyID }
            propertyTermsByProperty[propertyID] = nil
            for (typeID, list) in subjectTypePropertiesByType {
                subjectTypePropertiesByType[typeID] = list.filter { $0.property.id != propertyID }
            }
            return nextWriteEffects
        }
    }

    func listPropertyTerms(projectDir: String, propertyID: String) async throws -> [CatalogPropertyTerm] {
        try await script.enter(CoreMethod.listPropertyTerms, propertyID)
        return withState {
            markCatalogSessionHeld(projectDir)
            return propertyTermsByProperty[propertyID] ?? []
        }
    }

    func createPropertyTerm(
        projectDir: String,
        userID _: String,
        propertyID: String,
        label: String,
        description: String
    ) async throws -> (CatalogPropertyTerm, CatalogWriteEffects) {
        return try withState {
            markCatalogSessionHeld(projectDir)
            if let createPropertyTermError {
                throw createPropertyTermError
            }
            let key = FieldSlug.kebab(label)
            if key.isEmpty {
                throw StoreBoom.boom
            }
            if let property = (propertiesByProject[projectDir] ?? []).first(where: { $0.id == propertyID }),
               property.key == "place_relationship_type",
               property.origin == CatalogOrigin.provenencia
            {
                throw CoreInvokeError.coded(
                    status: 1, code: "propertyterms.locked", kind: .user, params: []
                )
            }
            let term = CatalogPropertyTerm(
                id: UUID().uuidString.lowercased(),
                propertyID: propertyID,
                key: key,
                origin: "user",
                label: label,
                description: description
            )
            propertyTermsByProperty[propertyID, default: []].append(term)
            return (term, nextWriteEffects)
        }
    }

    func assignSubjectTypeProperty(
        projectDir: String,
        userID _: String,
        subjectTypeID: String,
        propertyID: String
    ) async throws -> CatalogWriteEffects {
        try await script.enter(CoreMethod.assignSubjectTypeProperty, subjectTypeID)
        return withState {
            markCatalogSessionHeld(projectDir)
            appendBinding(typeID: subjectTypeID, propertyID: propertyID, projectDir: projectDir)
            return nextWriteEffects
        }
    }

    /// Adds the Property to the type's list, last. Runs inside the caller's `withState`; a repeat is a no-op.
    private func appendBinding(typeID: String, propertyID: String, projectDir: String) {
        let property = (propertiesByProject[projectDir] ?? []).first { $0.id == propertyID }
            ?? CatalogProperty(
                id: propertyID, key: "prop", origin: "user", label: "Prop",
                description: "", valueType: "text"
            )
        var list = subjectTypePropertiesByType[typeID] ?? []
        guard !list.contains(where: { $0.property.id == propertyID }) else { return }
        list.append(CatalogSubjectTypeProperty(property: property, sortOrder: list.count, locked: false))
        subjectTypePropertiesByType[typeID] = list
    }

    func removeSubjectTypeProperty(
        projectDir: String,
        userID _: String,
        subjectTypeID: String,
        propertyID: String
    ) async throws -> CatalogWriteEffects {
        return try withState {
            markCatalogSessionHeld(projectDir)
            if let field = subjectTypePropertiesByType[subjectTypeID]?.first(where: { $0.property.id == propertyID }),
               field.locked
            {
                throw CoreInvokeError.coded(status: 1, code: "subjectvocab.locked", kind: .conflict, params: [])
            }
            subjectTypePropertiesByType[subjectTypeID]?.removeAll { $0.property.id == propertyID }
            return nextWriteEffects
        }
    }

    func listConnectRules() async throws -> [CatalogConnectRule] {
        return try withState {
            if let listConnectRulesError {
                throw listConnectRulesError
            }
            return connectRules
        }
    }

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
        observations drafts: [CatalogObservationDraft],
        citationID: String?
    ) async throws -> (CatalogSubject, CatalogCitation, [CatalogObservation], CatalogWriteEffects) {
        // Validate and pick the bridge type under the lock; `createSubject` and
        // the citation write below take it themselves.
        let plan: (rule: CatalogConnectRule, typeID: String, cell: CatalogGridCell, graphID: String, sourceID: String) = try withState {
            recordedCalls.append(
                "createCitedBridge citationID=\(citationID ?? "nil") observations=\(drafts.count)"
            )
            markCatalogSessionHeld(projectDir)
            if let createCitedBridgeError { throw createCitedBridgeError }
            let all = subjectsByGraph.values.flatMap { $0 }
            let from = all.first(where: { $0.id == fromSubjectID })
            let to = all.first(where: { $0.id == toSubjectID })
            guard let from, let to, from.id != to.id else {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            let fromKey = subjectTypesByProject[projectDir]?.first(where: { $0.id == from.subjectTypeID })?.key ?? ""
            let toKey = subjectTypesByProject[projectDir]?.first(where: { $0.id == to.subjectTypeID })?.key ?? ""
            let rule = CatalogConnectRule.match(from: fromKey, to: toKey, in: connectRules)
            if rule.refuse {
                throw CoreInvokeError.coded(status: 1, code: "connect.refused", kind: .user, params: [])
            }
            if !bridgeTypeKey.isEmpty, bridgeTypeKey != rule.bridgeTypeKey {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            if drafts.contains(where: { !$0.subjectID.isEmpty }) {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            let expectedKeys = rule.sentencePropertyKeys
            let properties = propertiesByProject[projectDir] ?? []
            let draftKeys = Set(drafts.compactMap { draft in
                properties.first { $0.id == draft.propertyID }?.key
            })
            if draftKeys != expectedKeys || drafts.count != expectedKeys.count {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            if let citationID, !citationID.isEmpty {
                let fieldsUsed = !locatorJSON.isEmpty || !transcription.isEmpty
                    || !citationDescription.isEmpty || transcriptionUncertain || !transcriptionNote.isEmpty
                    || !citationNotes.isEmpty || !artifactID.isEmpty
                if fieldsUsed {
                    throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
                }
            }
            guard let fromPos = subjectPositionsBySubject[from.id],
                  let toPos = subjectPositionsBySubject[to.id]
            else {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            guard let type = subjectTypesByProject[projectDir]?.first(where: { $0.key == rule.bridgeTypeKey }) else {
                throw StoreBoom.boom
            }
            let midX = Self.floorDiv(fromPos.gridX + toPos.gridX + 1, 2)
            let midY = Self.floorDiv(fromPos.gridY + toPos.gridY + 1, 2)
            // The bridge lands on its from-end's graph.
            let graphID = graphOfSubject(from.id) ?? ""
            return (rule, type.id, CatalogGridCell(gridX: midX, gridY: midY), graphID, from.sourceID)
        }
        let (subject, _) = try await createSubject(
            projectDir: projectDir,
            userID: userID,
            graphID: plan.graphID,
            subjectTypeID: plan.typeID,
            label: "",
            description: description,
            placement: plan.cell
        )
        var stamped = drafts
        for index in stamped.indices {
            stamped[index].subjectID = subject.id
        }
        let citation: CatalogCitation
        let observations: [CatalogObservation]
        if let citationID, !citationID.isEmpty {
            guard let existing = withState({ citationsByID[citationID] }) else {
                throw CoreInvokeError.coded(status: 1, code: "connect.invalid", kind: .user, params: [])
            }
            citation = existing
            observations = try await addObservationsToCitation(
                projectDir: projectDir,
                userID: userID,
                citationID: citationID,
                observations: stamped,
                allowEdgeRows: true
            )
        } else {
            (citation, observations, _) = try await createCitationWithObservations(
                projectDir: projectDir,
                userID: userID,
                graphID: plan.graphID,
                artifactID: artifactID,
                locatorJSON: locatorJSON,
                transcription: transcription,
                description: citationDescription,
                transcriptionUncertain: transcriptionUncertain,
                transcriptionNote: transcriptionNote,
                citationNotes: citationNotes,
                observations: stamped,
                metadata: nil
            )
        }
        withState {
            let catalogProperties = propertiesByProject[projectDir] ?? []
            for obs in observations {
                let propertyKey = catalogProperties.first(where: { $0.id == obs.propertyID })?.key ?? obs.propertyKey
                if plan.rule.edges.contains(where: { $0.propertyKey == propertyKey }) {
                    edgeObservationIDs.insert(obs.id)
                }
            }
        }
        return (subject, citation, observations, nextWriteEffects)
    }

    private static func floorDiv(_ a: Int64, _ b: Int64) -> Int64 {
        guard b != 0 else { return 0 }
        var q = a / b
        if (a ^ b) < 0 && a % b != 0 {
            q -= 1
        }
        return q
    }

    private func isEdgeLocked(observation: CatalogObservation, projectDir: String) -> Bool {
        if edgeObservationIDs.contains(observation.id) { return true }
        let subject = subjectsByGraph.values.flatMap { $0 }.first(where: { $0.id == observation.subjectID })
        let typeKey = subject.flatMap { subject in
            subjectTypesByProject[projectDir]?.first(where: { $0.id == subject.subjectTypeID })?.key
        } ?? ""
        let propertyKey = observation.propertyKey.isEmpty
            ? (propertiesByProject[projectDir]?.first(where: { $0.id == observation.propertyID })?.key ?? "")
            : observation.propertyKey
        return connectRules.contains { rule in
            !rule.refuse && rule.bridgeTypeKey == typeKey && rule.edges.contains { $0.propertyKey == propertyKey }
        }
    }

    private func edgeLockedError() -> CoreInvokeError {
        CoreInvokeError.coded(status: 1, code: "observations.edge_locked", kind: .conflict, params: [])
    }

    func createCitationWithObservations(
        projectDir: String,
        userID _: String,
        graphID: String,
        artifactID: String,
        locatorJSON: String,
        transcription: String,
        description: String,
        transcriptionUncertain: Bool,
        transcriptionNote: String,
        citationNotes: [String],
        observations drafts: [CatalogObservationDraft],
        metadata: CatalogMetadataDraft?
    ) async throws -> (CatalogCitation, [CatalogObservation], CatalogWriteEffects) {
        withState {
            recordedCalls.append("createCitationWithObservations graph=\(graphID) observations=\(drafts.count)")
            createCitationMetadata.append(metadata)
        }
        await createCitationHold.wait()
        return try withState {
            markCatalogSessionHeld(projectDir)
            let citation = CatalogCitation(
                id: UUID().uuidString.lowercased(),
                ref: "CIT-FAKE1",
                artifactID: artifactID,
                locatorJSON: locatorJSON,
                transcription: transcription,
                description: description,
                transcriptionUncertain: transcriptionUncertain,
                transcriptionNote: transcriptionNote
            )
            citationsByID[citation.id] = citation
            citationNotesByID[citation.id] = citationNotes
            // A new Citation holds no value of its own but the draft's: its board is what it inherits.
            var board = draftMetadataBoardEntries[Self.draftBoardKey(
                parents: [MetadataOwner(level: .graph, id: graphID), MetadataOwner(level: .artifact, id: artifactID)],
                owner: nil,
                level: .citation
            )] ?? []
            for value in metadata?.values ?? [] {
                if let index = board.firstIndex(where: { $0.field.id == value.fieldID }) {
                    board[index].valueText = value.valueText
                    board[index].hasValue = true
                    board[index].mark = value.mark
                } else if let field = (fieldsByProject[projectDir] ?? []).first(where: { $0.id == value.fieldID }) {
                    board.append(
                        CatalogMetadataEntry(
                            field: field, valueText: value.valueText, hasValue: true, suggested: false,
                            sortOrder: Int32(board.count), mark: value.mark
                        )
                    )
                }
            }
            metadataByOwner[MetadataOwner(level: .citation, id: citation.id)] = board
            let created = try appendFakeObservations(
                projectDir: projectDir,
                citationID: citation.id,
                drafts: drafts
            )
            bumpActivity(owningSource(ofCitation: citation.id))
            return (citation, created, nextWriteEffects)
        }
    }

    func getCitation(
        projectDir: String,
        graphID: String,
        citationID: String
    ) async throws -> (CatalogCitation, [String], [CatalogObservation]) {
        try await script.enter(CoreMethod.getCitation, citationID)
        return try withState {
            markCatalogSessionHeld(projectDir)
            guard let citation = citationsByID[citationID] else { throw StoreBoom.boom }
            let notes = citationNotesByID[citationID] ?? []
            let observations = (observationsByGraph[graphID] ?? [])
                .filter { $0.citationID == citationID }
            return (citation, notes, observations)
        }
    }

    func addObservationsToCitation(
        projectDir: String,
        userID: String,
        citationID: String,
        observations drafts: [CatalogObservationDraft]
    ) async throws -> ([CatalogObservation], CatalogWriteEffects) {
        // Before the write, so a hold is a write that has not started and a scripted failure writes nothing.
        try await script.enter(CoreMethod.addObservationsToCitation, citationID)
        let written = try await addObservationsToCitation(
            projectDir: projectDir,
            userID: userID,
            citationID: citationID,
            observations: drafts,
            allowEdgeRows: false
        )
        return withState { (written, nextWriteEffects) }
    }

    private func addObservationsToCitation(
        projectDir: String,
        userID _: String,
        citationID: String,
        observations drafts: [CatalogObservationDraft],
        allowEdgeRows: Bool
    ) async throws -> [CatalogObservation] {
        return try withState {
            recordedCalls.append(
                "addObservationsToCitation citationID=\(citationID) observations=\(drafts.count)"
                    + drafts.compactMap { depictionRecord($0.depiction) }.joined()
            )
            markCatalogSessionHeld(projectDir)
            if let addObservationsToCitationError { throw addObservationsToCitationError }
            let written = try appendFakeObservations(
                projectDir: projectDir,
                citationID: citationID,
                drafts: drafts
            )
            if !allowEdgeRows {
                for obs in written where isEdgeLocked(observation: obs, projectDir: projectDir) {
                    throw edgeLockedError()
                }
            }
            let owner = owningSource(ofCitation: citationID)
            bumpActivity(owner)
            return written
        }
    }

    func updateCitation(
        projectDir: String,
        userID _: String,
        citationID: String,
        locatorJSON: String,
        transcription: String,
        description: String,
        transcriptionUncertain: Bool,
        transcriptionNote: String
    ) async throws -> (CatalogCitation, CatalogWriteEffects) {
        return try withState {
            recordedCalls.append("updateCitation citationID=\(citationID)")
            markCatalogSessionHeld(projectDir)
            guard var citation = citationsByID[citationID] else { throw StoreBoom.boom }
            citation.locatorJSON = locatorJSON
            citation.transcription = transcription
            citation.description = description
            citation.transcriptionUncertain = transcriptionUncertain
            citation.transcriptionNote = transcriptionNote
            citationsByID[citationID] = citation
            bumpActivity(owningSource(ofCitation: citationID))
            return (citation, nextWriteEffects)
        }
    }

    func updateObservation(
        projectDir: String,
        userID _: String,
        observation: CatalogObservation,
        depictionInput: CatalogDepictionValueInput?
    ) async throws -> (CatalogObservation, CatalogWriteEffects) {
        // Before the write, so a hold is a write that has not started and a scripted failure writes nothing.
        try await script.enter(
            CoreMethod.updateObservation,
            FakeUpdateObservationCall(observation: observation, depictionInput: depictionInput)
        )
        return try withState {
            if let depictionInput { recordedDepictionPaths.append(depictionInput.imagePath) }
            markCatalogSessionHeld(projectDir)
            let existing = observationsByGraph.values.flatMap { $0 }.first(where: { $0.id == observation.id })
            guard let existing else { throw StoreBoom.boom }
            if isEdgeLocked(observation: existing, projectDir: projectDir)
                || isEdgeLocked(observation: observation, projectDir: projectDir)
            {
                throw edgeLockedError()
            }
            var next = try fakeObservation(
                citationID: existing.citationID,
                id: existing.id,
                ref: existing.ref,
                row: observation
            )
            if let depictionInput {
                let stored = nextFakeDepiction(depictionInput)
                next.valueDepictionID = stored.0
                next.depiction = stored.1
            } else {
                next.valueDepictionID = existing.valueDepictionID
                next.depiction = existing.depiction
            }
            for (graphID, list) in observationsByGraph where list.contains(where: { $0.id == next.id }) {
                observationsByGraph[graphID] = list.map { $0.id == next.id ? next : $0 }
                bumpActivity(sourceOfGraph(graphID))
            }
            return (next, nextWriteEffects)
        }
    }

    func moveObservation(
        projectDir: String,
        userID _: String,
        observationID: String,
        citationID: String
    ) async throws -> ([CatalogObservation], CatalogWriteEffects) {
        // Before the write, so a scripted failure writes nothing. The fake keeps no engine rule:
        // it moves the named row alone and leaves the stored graph to the model's patch.
        try await script.enter(
            CoreMethod.moveObservation,
            FakeMoveObservationCall(observationID: observationID, citationID: citationID)
        )
        return try withState {
            markCatalogSessionHeld(projectDir)
            let existing = observationsByGraph.values.flatMap { $0 }.first(where: { $0.id == observationID })
            guard var moved = existing else { throw StoreBoom.boom }
            moved.citationID = citationID
            return ([moved], nextWriteEffects)
        }
    }

    func deleteObservation(projectDir: String, userID _: String, observationID: String) async throws -> CatalogWriteEffects {
        return try withState {
            recordedCalls.append("deleteObservation id=\(observationID)")
            markCatalogSessionHeld(projectDir)
            let existing = observationsByGraph.values.flatMap { $0 }.first(where: { $0.id == observationID })
            guard let existing else { throw StoreBoom.boom }
            if isEdgeLocked(observation: existing, projectDir: projectDir) {
                throw edgeLockedError()
            }
            for (graphID, list) in observationsByGraph where list.contains(where: { $0.id == observationID }) {
                observationsByGraph[graphID] = list.filter { $0.id != observationID }
                bumpActivity(sourceOfGraph(graphID))
            }
            return nextWriteEffects
        }
    }

    func deleteCitation(projectDir: String, userID _: String, citationID: String) async throws -> CatalogWriteEffects {
        return try withState {
            recordedCalls.append("deleteCitation id=\(citationID)")
            markCatalogSessionHeld(projectDir)
            let report = citationDeleteImpact(projectDir: projectDir, id: citationID)
            if !report.allowed {
                if report.gate == .notFound {
                    throw StoreBoom.boom
                }
                throw CoreInvokeError.coded(
                    status: 1,
                    code: "citations.in_use",
                    kind: .conflict,
                    params: []
                )
            }
            bumpActivity(owningSource(ofCitation: citationID))
            citationsByID.removeValue(forKey: citationID)
            citationNotesByID.removeValue(forKey: citationID)
            return nextWriteEffects
        }
    }

    func getPropertiesWorkspace(projectDir: String) async throws -> PropertiesSnapshot {
        try await script.enter(CoreMethod.getPropertiesWorkspace, projectDir)
        return withState {
            markCatalogSessionHeld(projectDir)
            let types = subjectTypesByProject[projectDir] ?? []
            var propertiesByTypeID: [String: [CatalogSubjectTypeProperty]] = [:]
            var presentationsByKey: [String: CatalogSubjectTypePresentation] = [:]
            for type in types {
                propertiesByTypeID[type.id] = subjectTypePropertiesByType[type.id] ?? []
                presentationsByKey[type.key] = subjectTypePresentations[type.key]
            }
            return PropertiesSnapshot(
                properties: propertiesByProject[projectDir] ?? [],
                types: types,
                propertiesByTypeID: propertiesByTypeID,
                presentationsByKey: presentationsByKey,
                valueTypeRules: valueTypeRules
            )
        }
    }

    func getUsedBy(projectDir: String, kind: CatalogUsedByKind) async throws -> [String: Int] {
        return try withState {
            markCatalogSessionHeld(projectDir)
            getUsedByCalls.append(kind)
            if let getUsedByError { throw getUsedByError }
            return usedByByKind[kind] ?? [:]
        }
    }

    func listObservationsByEvidenceGraph(projectDir: String, graphID: String) async throws -> [CatalogObservation] {
        return withState {
            markCatalogSessionHeld(projectDir)
            return observationsByGraph[graphID] ?? []
        }
    }

    func citationCountsByEvidenceGraph(projectDir: String, graphID: String) async throws -> [String: Int] {
        return withState {
            markCatalogSessionHeld(projectDir)
            citationCountsGraphIDs.append(graphID)
            guard evidenceGraphsByProject[projectDir]?.contains(where: { $0.id == graphID }) == true else {
                return [:]
            }
            // No membership rule in the fake: every seeded Citation counts on its Artifact,
            // as `listCitationsByArtifact` lists every seeded Citation.
            var counts: [String: Int] = [:]
            for citation in citationsByID.values {
                counts[citation.artifactID, default: 0] += 1
            }
            return counts
        }
    }

    func listEvidenceGraphProgress(projectDir: String) async throws -> [EvidenceGraphProgress] {
        await listEvidenceGraphProgressHold.wait()
        return try withState {
            markCatalogSessionHeld(projectDir)
            listEvidenceGraphProgressCalls += 1
            if let listEvidenceGraphProgressError { throw listEvidenceGraphProgressError }
            let ids = Set(
                (evidenceGraphsByProject[projectDir] ?? []).map(\.id) + subjectsByGraph.keys + graphProgressByGraph.keys
            )
            return ids.compactMap { id in
                let row = graphProgress(for: id, projectDir: projectDir)
                return row.isZero ? nil : row
            }
        }
    }

    func getEvidenceGraphProgress(projectDir: String, graphID: String) async throws -> EvidenceGraphProgress {
        return try withState {
            markCatalogSessionHeld(projectDir)
            getEvidenceGraphProgressCalls += 1
            if let getEvidenceGraphProgressError { throw getEvidenceGraphProgressError }
            return graphProgress(for: graphID, projectDir: projectDir)
        }
    }

    func getDeleteImpact(projectDir: String, kind: DeleteImpactKind, id: String) async throws -> CatalogDeleteImpact {
        try await script.enter(CoreMethod.getDeleteImpact, (kind: kind.rawValue, id: id))
        return withState {
            markCatalogSessionHeld(projectDir)
            if let override = deleteImpactByID[id] {
                return override
            }
            if kind == .source {
                let arts = artifactsBySource[id] ?? []
                let subs = subjectsOfSource(id)
                var groups: [CatalogDeleteImpactGroup] = []
                if !arts.isEmpty {
                    groups.append(
                        CatalogDeleteImpactGroup(
                            via: "artifacts.source_id",
                            kind: "artifact",
                            total: arts.count,
                            listed: arts.prefix(20).map {
                                CatalogDeleteImpactListed(
                                    id: $0.id,
                                    ref: $0.ref,
                                    title: $0.label,
                                    location: WorkspaceLocation(
                                        section: .sources,
                                        sourceId: id,
                                        artifactId: $0.id,
                                        sourceSurface: .page,
                                        ref: $0.ref,
                                        title: $0.label
                                    )
                                )
                            }
                        )
                    )
                }
                if !subs.isEmpty {
                    groups.append(
                        CatalogDeleteImpactGroup(
                            via: "subjects.source_id",
                            kind: "subject",
                            total: subs.count,
                            listed: subs.prefix(20).map { subject in
                                CatalogDeleteImpactListed(
                                    id: subject.id,
                                    ref: subject.ref,
                                    title: subject.label,
                                    location: subjectGraphLocation(sourceID: id, subjectID: subject.id)
                                )
                            }
                        )
                    )
                }
                if !groups.isEmpty {
                    return CatalogDeleteImpact(allowed: false, gate: .inbound, groups: groups)
                }
            }
            if kind == .artifact {
                let cites = citationsByID.values.filter { $0.artifactID == id }
                if !cites.isEmpty {
                    let sourceID = artifactsBySource.first { _, arts in
                        arts.contains { $0.id == id }
                    }?.key
                    return CatalogDeleteImpact(
                        allowed: false,
                        gate: .inbound,
                        groups: [
                            CatalogDeleteImpactGroup(
                                via: "citations.artifact_id",
                                kind: "citation",
                                total: cites.count,
                                listed: cites.prefix(20).map {
                                    CatalogDeleteImpactListed(
                                        id: $0.id,
                                        ref: $0.ref,
                                        title: $0.transcription,
                                        location: SourcesListNavigation.canvasLocation(
                                            sourceId: sourceID ?? "",
                                            sourceRef: "",
                                            sourceTitle: "",
                                            graphId: firstGraphID(ofArtifact: $0.artifactID) ?? "",
                                            subjectId: nil
                                        ).showingComposer(citationID: $0.id, artifactID: $0.artifactID)
                                    )
                                }
                            ),
                        ]
                    )
                }
            }
            if kind == .subject {
                return subjectDeleteImpact(projectDir: projectDir, id: id)
            }
            if kind == .citation {
                return citationDeleteImpact(projectDir: projectDir, id: id)
            }
            if kind == .observation {
                return observationDeleteImpact(projectDir: projectDir, id: id)
            }
            if kind == .sourceType {
                return sourceTypeDeleteImpact(projectDir: projectDir, id: id)
            }
            if kind == .metadataField {
                return metadataFieldDeleteImpact(projectDir: projectDir, id: id)
            }
            if fixtureContains(projectDir: projectDir, id: id) {
                return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
            }
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
    }

    private func sourcesHoldingField(projectDir: String, fieldID: String) -> [CatalogSource] {
        (sourcesByProject[projectDir] ?? []).filter { source in
            (metadataByOwner[MetadataOwner(level: .source, id: source.id)] ?? []).contains { $0.field.id == fieldID && $0.hasValue }
        }
    }

    private func metadataFieldDeleteImpact(projectDir: String, id: String) -> CatalogDeleteImpact {
        guard let field = (fieldsByProject[projectDir] ?? []).first(where: { $0.id == id }) else {
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
        if CatalogOrigin.isPlugin(field.origin) {
            return CatalogDeleteImpact(allowed: false, gate: .originLocked, groups: [])
        }
        let inbound = sourcesHoldingField(projectDir: projectDir, fieldID: id)
        let total = inbound.isEmpty ? field.usedBy : inbound.count
        if total == 0 {
            return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        return CatalogDeleteImpact(
            allowed: false,
            gate: .inbound,
            groups: [
                CatalogDeleteImpactGroup(
                    via: "source_metadata.field_id",
                    kind: "source",
                    total: total,
                    listed: inbound.prefix(20).map {
                        CatalogDeleteImpactListed(
                            id: $0.id,
                            ref: $0.ref,
                            title: $0.title.isEmpty ? $0.ref : $0.title,
                            location: WorkspaceLocation.sourcePage(
                                sourceId: $0.id,
                                ref: $0.ref,
                                title: $0.title.isEmpty ? $0.ref : $0.title
                            )
                        )
                    }
                ),
            ]
        )
    }

    private func sourceTypeDeleteImpact(projectDir: String, id: String) -> CatalogDeleteImpact {
        guard let type = (sourceTypesByProject[projectDir] ?? []).first(where: { $0.id == id }) else {
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
        if CatalogOrigin.isPlugin(type.origin) {
            return CatalogDeleteImpact(allowed: false, gate: .originLocked, groups: [])
        }
        let inbound = (sourcesByProject[projectDir] ?? []).filter { $0.sourceTypeID == id }
        let total = inbound.isEmpty ? type.usedBy : inbound.count
        if total == 0 {
            return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        return CatalogDeleteImpact(
            allowed: false,
            gate: .inbound,
            groups: [
                CatalogDeleteImpactGroup(
                    via: "sources.source_type_id",
                    kind: "source",
                    total: total,
                    listed: inbound.prefix(20).map {
                        CatalogDeleteImpactListed(
                            id: $0.id,
                            ref: $0.ref,
                            title: $0.title.isEmpty ? $0.ref : $0.title,
                            location: WorkspaceLocation.sourcePage(
                                sourceId: $0.id,
                                ref: $0.ref,
                                title: $0.title.isEmpty ? $0.ref : $0.title
                            )
                        )
                    }
                ),
            ]
        )
    }

    private func citationDeleteImpact(projectDir: String, id: String) -> CatalogDeleteImpact {
        guard citationsByID[id] != nil else {
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
        let observations = observationsByGraph.values.flatMap { $0 }.filter { $0.citationID == id }
        if observations.isEmpty {
            return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        }
        return CatalogDeleteImpact(
            allowed: false,
            gate: .inbound,
            groups: [observationImpactGroup(via: "observations.citation_id", observations: observations)]
        )
    }

    private func observationDeleteImpact(projectDir: String, id: String) -> CatalogDeleteImpact {
        let existing = observationsByGraph.values.flatMap { $0 }.first { $0.id == id }
        guard let existing else {
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
        if isEdgeLocked(observation: existing, projectDir: projectDir) {
            return CatalogDeleteImpact(allowed: false, gate: .edgeLocked, groups: [])
        }
        return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
    }

    private func subjectDeleteImpact(projectDir: String, id: String) -> CatalogDeleteImpact {
        guard subjectsByGraph.values.contains(where: { $0.contains(where: { $0.id == id }) }) else {
            return CatalogDeleteImpact(allowed: false, gate: .notFound, groups: [])
        }
        let observations = observationsByGraph.values.flatMap { $0 }
        let asEndpoint = observations.filter { $0.valueSubjectID == id }
        let asOwner = observations.filter {
            $0.subjectID == id && !isConnectionFacet($0, projectDir: projectDir)
        }
        var groups: [CatalogDeleteImpactGroup] = []
        if !asOwner.isEmpty {
            groups.append(observationImpactGroup(via: "observations.subject_id", observations: asOwner))
        }
        if !asEndpoint.isEmpty {
            groups.append(observationImpactGroup(via: "observations.value_subject_id", observations: asEndpoint))
        }
        var cascades: [CatalogDeleteImpactGroup] = []
        if let entity = membershipBySubject[id]?.entity {
            cascades.append(
                CatalogDeleteImpactGroup(
                    via: "identity_claims.subject_id",
                    kind: "canonical_entity",
                    total: 1,
                    listed: [
                        CatalogDeleteImpactListed(
                            id: entity.id,
                            ref: entity.ref,
                            title: entity.ref,
                            location: WorkspaceLocation(section: .sources, ref: entity.ref, title: entity.ref)
                        ),
                    ]
                )
            )
        }
        if groups.isEmpty {
            return CatalogDeleteImpact(allowed: true, gate: .ok, groups: [], cascades: cascades)
        }
        return CatalogDeleteImpact(allowed: false, gate: .inbound, groups: groups, cascades: cascades)
    }

    private func observationImpactGroup(
        via: String,
        observations: [CatalogObservation]
    ) -> CatalogDeleteImpactGroup {
        CatalogDeleteImpactGroup(
            via: via,
            kind: "observation",
            total: observations.count,
            listed: observations.prefix(20).map { observation in
                let owner = subjectsByGraph.values.flatMap { $0 }.first(where: { $0.id == observation.subjectID })
                var title = observation.propertyLabel
                if !observation.valueText.isEmpty {
                    title = title.isEmpty
                        ? observation.valueText
                        : "\(title): \(observation.valueText)"
                }
                if title.isEmpty {
                    title = observation.ref
                }
                return CatalogDeleteImpactListed(
                    id: observation.id,
                    ref: observation.ref,
                    title: title,
                    location: subjectGraphLocation(
                        sourceID: owner?.sourceID ?? "",
                        subjectID: observation.subjectID
                    )
                )
            }
        )
    }

    private func isConnectionFacet(_ observation: CatalogObservation, projectDir: String) -> Bool {
        if isEdgeLocked(observation: observation, projectDir: projectDir) {
            return true
        }
        let propertyKey = observation.propertyKey.isEmpty
            ? (propertiesByProject[projectDir]?.first(where: { $0.id == observation.propertyID })?.key ?? "")
            : observation.propertyKey
        return propertyKey == SeededPropertyKey.role || propertyKey == SeededPropertyKey.relationshipType
    }

    private func fixtureContains(projectDir: String, id: String) -> Bool {
        if (sourcesByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if artifactsBySource.values.contains(where: { $0.contains(where: { $0.id == id }) }) { return true }
        if (subjectTypesByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if subjectsByGraph.values.contains(where: { $0.contains(where: { $0.id == id }) }) { return true }
        if (sourceTypesByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if (fieldsByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if (propertiesByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if propertyTermsByProperty.values.contains(where: { $0.contains(where: { $0.id == id }) }) { return true }
        if (credibilityGradesByProject[projectDir] ?? []).contains(where: { $0.id == id }) { return true }
        if citationsByID[id] != nil { return true }
        if observationsByGraph.values.contains(where: { $0.contains(where: { $0.id == id }) }) { return true }
        return false
    }

    /// Subject type keys Promote starts from; the fake has no origin to check.
    private static let primaryTypeKeys = Set(EvidencePrimaryKind.allCases.map(\.rawValue))

    private func graphProgress(for graphID: String, projectDir: String) -> EvidenceGraphProgress {
        if let override = graphProgressByGraph[graphID] {
            return override
        }
        let sourceTypeIDs = Set(
            (subjectTypesByProject[projectDir] ?? []).filter { $0.key == "source" }.map(\.id)
        )
        let subjects = (subjectsByGraph[graphID] ?? []).filter { !sourceTypeIDs.contains($0.subjectTypeID) }
        let observations = observationsByGraph[graphID] ?? []
        return EvidenceGraphProgress(
            graphId: graphID,
            subjectCount: subjects.count,
            observationCount: observations.count,
            filedCount: 0
        )
    }


    private func personNames(for citationID: String, graphID: String, projectDir: String) -> [String] {
        let personTypeIDs = Set(
            (subjectTypesByProject[projectDir] ?? []).filter { $0.key == "person" }.map(\.id)
        )
        let subjects = subjectsByGraph[graphID] ?? []
        func label(_ id: String) -> String? {
            guard let subject = subjects.first(where: { $0.id == id }),
                  personTypeIDs.contains(subject.subjectTypeID)
            else { return nil }
            return subject.trimmedLabel
        }
        var firstID: [String: String] = [:]
        var labels: [String: String] = [:]
        let observations = (observationsByGraph[graphID] ?? [])
            .filter { $0.citationID == citationID }
            .sorted { $0.id < $1.id }
        for observation in observations {
            if let name = label(observation.subjectID), firstID[observation.subjectID] == nil {
                firstID[observation.subjectID] = observation.id
                labels[observation.subjectID] = name
            }
            if let name = label(observation.valueSubjectID), firstID[observation.valueSubjectID] == nil {
                firstID[observation.valueSubjectID] = observation.id
                labels[observation.valueSubjectID] = name
            }
        }
        return firstID
            .sorted { $0.value < $1.value }
            .prefix(6)
            .compactMap { labels[$0.key] }
    }

    func listCitationsByArtifact(
        projectDir: String,
        graphID: String,
        artifactID: String
    ) async throws -> [CatalogListedCitation] {
        await listCitationsHold.wait()
        return try withState {
            markCatalogSessionHeld(projectDir)
            if let listCitationsByArtifactError { throw listCitationsByArtifactError }
            // Oldest first, as the engine lists them (ids are time-ordered).
            let listed = citationsByID.values
                .filter { $0.artifactID == artifactID }
                .sorted { $0.id < $1.id }
            return listed.map { citation in
                let count = (observationsByGraph[graphID] ?? [])
                    .filter { $0.citationID == citation.id }
                    .count
                return CatalogListedCitation(
                    citation: citation,
                    observationCount: count,
                    subjectNames: personNames(for: citation.id, graphID: graphID, projectDir: projectDir),
                    metadata: metadataByOwner[MetadataOwner(level: .citation, id: citation.id)] ?? [],
                    pageLabel: listedPageLabels[citation.id] ?? ""
                )
            }
        }
    }

    private func fakeObservation(
        citationID: String,
        id: String,
        ref: String,
        row: CatalogObservation
    ) throws -> CatalogObservation {
        guard subjectsByGraph.values.flatMap({ $0 }).contains(where: { $0.id == row.subjectID }) else {
            throw StoreBoom.boom
        }
        let property = propertiesByProject.values.flatMap { $0 }.first(where: { $0.id == row.propertyID })
        var displayText = row.valueText
        if displayText.isEmpty, !row.valueTermID.isEmpty {
            displayText = propertyTermsByProperty[row.propertyID]?
                .first(where: { $0.id == row.valueTermID })?
                .label ?? ""
        }
        if displayText.isEmpty, !row.nameForm.isEmpty {
            displayText = row.nameForm
        }
        if displayText.isEmpty, let date = row.date {
            displayText = DateValueDisplay.string(for: date)
        }
        if displayText.isEmpty, !row.valueSubjectID.isEmpty {
            displayText = subjectsByGraph.values
                .flatMap { $0 }
                .first(where: { $0.id == row.valueSubjectID })?
                .label ?? ""
        }
        return CatalogObservation(
            id: id,
            ref: ref,
            citationID: citationID,
            subjectID: row.subjectID,
            propertyID: row.propertyID,
            polarity: row.polarity.isEmpty ? "positive" : row.polarity,
            valueText: displayText,
            valueInteger: row.valueInteger,
            valueBoolean: row.valueBoolean,
            valueDateID: row.valueDateID,
            date: row.date,
            valueNameID: row.valueNameID,
            nameForm: row.nameForm,
            nameParts: row.nameParts,
            valueSubjectID: row.valueSubjectID,
            valueTermID: row.valueTermID,
            propertyKey: row.propertyKey.isEmpty ? (property?.key ?? "") : row.propertyKey,
            propertyLabel: row.propertyLabel.isEmpty ? (property?.label ?? "") : row.propertyLabel,
            propertyValueType: row.propertyValueType.isEmpty ? (property?.valueType ?? "") : row.propertyValueType,
            valueTermKey: row.valueTermKey.isEmpty
                ? (propertyTermsByProperty[row.propertyID]?.first(where: { $0.id == row.valueTermID })?.key ?? "")
                : row.valueTermKey,
            valueTermOrigin: row.valueTermOrigin.isEmpty
                ? (propertyTermsByProperty[row.propertyID]?.first(where: { $0.id == row.valueTermID })?.origin ?? "")
                : row.valueTermOrigin
        )
    }

    /// ` depiction=1 depictionFile=present|missing` for a depiction input, else nil.
    private func depictionRecord(_ input: CatalogDepictionValueInput?) -> String? {
        guard let input else { return nil }
        recordedDepictionPaths.append(input.imagePath)
        let present = FileManager.default.fileExists(atPath: input.imagePath)
        return " depiction=1 depictionFile=\(present ? "present" : "missing")"
    }

    private func nextFakeDepiction(_ input: CatalogDepictionValueInput) -> (String, CatalogDepictionValue) {
        depictionSequence += 1
        let id = "dep-\(depictionSequence)"
        return (id, CatalogDepictionValue(regionJSON: input.regionJSON, imageRelPath: "objects/fake/\(id).png"))
    }

    private func appendFakeObservations(
        projectDir: String,
        citationID: String,
        drafts: [CatalogObservationDraft]
    ) throws -> [CatalogObservation] {
        if drafts.isEmpty {
            return []
        }
        var created: [CatalogObservation] = []
        for draft in drafts {
            guard let graphID = graphOfSubject(draft.subjectID) else {
                throw StoreBoom.boom
            }
            let property = propertiesByProject[projectDir]?.first(where: { $0.id == draft.propertyID })
            var displayText = draft.valueText
            if displayText.isEmpty, !draft.valueTermID.isEmpty {
                displayText = propertyTermsByProperty[draft.propertyID]?
                    .first(where: { $0.id == draft.valueTermID })?
                    .label ?? ""
            }
            if displayText.isEmpty, !draft.nameForm.isEmpty {
                displayText = draft.nameForm
            }
            if displayText.isEmpty, let date = draft.date {
                displayText = DateValueDisplay.string(for: date)
            }
            if displayText.isEmpty, !draft.valueSubjectID.isEmpty {
                displayText = subjectsByGraph.values
                    .flatMap { $0 }
                    .first(where: { $0.id == draft.valueSubjectID })?
                    .label ?? ""
            }
            var obs = CatalogObservation(
                id: UUID().uuidString.lowercased(),
                ref: "OBS-FAKE1",
                citationID: citationID,
                subjectID: draft.subjectID,
                propertyID: draft.propertyID,
                polarity: draft.polarity.isEmpty ? "positive" : draft.polarity,
                valueText: displayText,
                valueInteger: draft.valueInteger,
                valueBoolean: draft.valueBoolean,
                valueDateID: draft.valueDateID,
                date: draft.date,
                valueNameID: draft.valueNameID,
                nameForm: draft.nameForm,
                nameParts: draft.nameParts,
                valueSubjectID: draft.valueSubjectID,
                valueTermID: draft.valueTermID,
                propertyKey: property?.key ?? "",
                propertyLabel: property?.label ?? "",
                propertyValueType: property?.valueType ?? "",
                valueTermKey: propertyTermsByProperty[draft.propertyID]?
                    .first(where: { $0.id == draft.valueTermID })?
                    .key ?? "",
                valueTermOrigin: propertyTermsByProperty[draft.propertyID]?
                    .first(where: { $0.id == draft.valueTermID })?
                    .origin ?? ""
            )
            if let input = draft.depiction {
                let stored = nextFakeDepiction(input)
                obs.valueDepictionID = stored.0
                obs.depiction = stored.1
            }
            observationsByGraph[graphID, default: []].append(obs)
            created.append(obs)
        }
        return created
    }

    /// Appends a new Source with its Default graph, which links the Source's
    /// Artifacts (a copy's), and bumps it like the engine's `sources` insert,
    /// reporting the Default graph. Call inside `withState`.
    private func insertSource(
        _ source: CatalogSource,
        projectDir: String
    ) -> (CatalogSource, CatalogWriteEffects) {
        var source = source
        if source.createdAt.isEmpty { source.createdAt = Self.createdAtStamp }
        sourcesByProject[projectDir, default: []].append(source)
        _ = appendGraph(
            projectDir: projectDir, sourceID: source.id, name: "Default", description: "",
            artifactIDs: (artifactsBySource[source.id] ?? []).map(\.id)
        )
        bumpActivity(source.id)
        return (sourcesByProject[projectDir]?.first { $0.id == source.id } ?? source, nextWriteEffects)
    }

    /// Appends an Evidence graph to the project's list. Call inside `withState`.
    private func appendGraph(
        projectDir: String,
        sourceID: String,
        name: String,
        description: String,
        artifactIDs: [String]
    ) -> CatalogEvidenceGraph {
        let newID = nextEvidenceGraphID ?? UUID().uuidString.lowercased()
        nextEvidenceGraphID = nil
        let graph = CatalogEvidenceGraph(
            id: newID,
            ref: "GPH-FAKE1",
            sourceID: sourceID,
            name: name,
            description: description,
            artifactIDs: artifactIDs
        )
        evidenceGraphsByProject[projectDir, default: []].append(graph)
        return graph
    }

    /// The Source of an Evidence graph, over every project's graph list. Call inside `withState`.
    private func sourceOfGraph(_ graphID: String) -> String? {
        for graphs in evidenceGraphsByProject.values {
            if let graph = graphs.first(where: { $0.id == graphID }) { return graph.sourceID }
        }
        return nil
    }

    /// The ids of every Evidence graph of a Source. Call inside `withState`.
    private func graphIDsOfSource(_ sourceID: String) -> [String] {
        var ids = evidenceGraphsByProject.values.flatMap { $0 }.filter { $0.sourceID == sourceID }.map(\.id)
        for (graphID, list) in subjectsByGraph where !ids.contains(graphID) && list.first?.sourceID == sourceID {
            ids.append(graphID)
        }
        return ids
    }

    /// Every Subject of a Source, over its graphs. Call inside `withState`.
    private func subjectsOfSource(_ sourceID: String) -> [CatalogSubject] {
        graphIDsOfSource(sourceID).flatMap { subjectsByGraph[$0] ?? [] }
    }

    /// The graph of a Subject, opened with that Subject selected: the one shape a Subject row and an
    /// Observation row of a Delete impact report share, as Go's `projectSubject` builds it. Call
    /// inside `withState`.
    private func subjectGraphLocation(sourceID: String, subjectID: String) -> WorkspaceLocation {
        SourcesListNavigation.canvasLocation(
            sourceId: sourceID,
            sourceRef: "",
            sourceTitle: "",
            graphId: graphOfSubject(subjectID) ?? "",
            subjectId: subjectID
        )
    }

    /// The Evidence graph a Subject is on. Call inside `withState`.
    private func graphOfSubject(_ subjectID: String) -> String? {
        subjectsByGraph.first(where: { $0.value.contains { $0.id == subjectID } })?.key
    }

    /// The first graph whose `artifactIDs` contains the Artifact. Call inside `withState`.
    private func firstGraphID(ofArtifact artifactID: String) -> String? {
        for graphs in evidenceGraphsByProject.values {
            if let graph = graphs.first(where: { $0.artifactIDs.contains(artifactID) }) {
                return graph.id
            }
        }
        return nil
    }

    /// Moves a Source row's Updated revision when it lives in a project list.
    private func bumpActivity(_ sourceID: String?) {
        guard let sourceID else { return }
        for (project, var list) in sourcesByProject {
            guard let idx = list.firstIndex(where: { $0.id == sourceID }) else { continue }
            list[idx].updated = CatalogActivity(revision: nextAuditRevision, at: "2026-10-15T16:00:00Z")
            nextAuditRevision += 1
            sourcesByProject[project] = list
            return
        }
    }

    private func owningSource(ofCitation citationID: String) -> String? {
        if let artifactID = citationsByID[citationID]?.artifactID,
           let owner = artifactsBySource.first(where: { entry in entry.value.contains { $0.id == artifactID } })?.key
        {
            return owner
        }
        return observationsByGraph.first(where: { entry in
            entry.value.contains { $0.citationID == citationID }
        }).flatMap { sourceOfGraph($0.key) }
    }

    private func withState<T>(_ body: () throws -> T) rethrows -> T {
        try stateLock.withLock(body)
    }

    private func markCatalogSessionHeld(_ projectDir: String) {
        heldCatalogProjectDir = projectDir
    }

    /// Resolves list/identity paint fields from persisted cover mode.
    /// Source cover is type icon or a raster path — never Artifact file-type MIME.
    /// Also sets `hasArtifact` from the Artifact bag (fileless counts).
    private func enrichCoverFields(_ source: CatalogSource) -> CatalogSource {
        var copy = source
        let arts = artifactsBySource[copy.id] ?? []
        copy.hasArtifact = !arts.isEmpty
        copy.thumbnailRelPath = ""
        copy.thumbnailMediaType = ""
        copy.thumbnailOriginalFilename = ""
        guard copy.coverMode == "artifact", !copy.primaryArtifactID.isEmpty else {
            return copy
        }
        guard let art = arts.first(where: { $0.id == copy.primaryArtifactID }),
              !art.thumbnailRelPath.isEmpty
        else {
            return copy
        }
        copy.thumbnailRelPath = art.thumbnailRelPath
        return copy
    }
}

private enum StoreBoom: Error { case boom }

/// The arguments `FakeStore.createProperty` records on `FakeStore.script`.
struct FakeCreatePropertyCall: Sendable {
    let label: String
    let subjectTypeIDs: [String]
}

/// The arguments `FakeStore.updateObservation` records on `FakeStore.script`: the Observation and
/// the depiction input it was called with, and whether that input's image file was there at the call.
struct FakeMoveObservationCall: Sendable {
    let observationID: String
    let citationID: String
}

struct FakeUpdateObservationCall: Sendable {
    let observation: CatalogObservation
    let depictionInput: CatalogDepictionValueInput?
    let depictionFileWasPresent: Bool

    init(observation: CatalogObservation, depictionInput: CatalogDepictionValueInput?) {
        self.observation = observation
        self.depictionInput = depictionInput
        depictionFileWasPresent = depictionInput.map { FileManager.default.fileExists(atPath: $0.imagePath) } ?? false
    }
}
#endif
