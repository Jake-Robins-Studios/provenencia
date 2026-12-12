import Foundation
import SwiftProtobuf

enum CoreErrorKind: Equatable, Sendable {
    case unspecified
    case user
    case conflict
    case notFound
    case `internal`

    init(_ proto: Provenencia_Engine_V1_ErrorKind) {
        switch proto {
        case .user: self = .user
        case .conflict: self = .conflict
        case .notFound: self = .notFound
        case .internal: self = .internal
        case .unspecified, .UNRECOGNIZED:
            self = .unspecified
        }
    }
}

enum CoreInvokeError: Error, Equatable {
    /// FFI status 1 with a decoded protobuf Error.
    case coded(status: Int32, code: String, kind: CoreErrorKind, params: [String])
    /// `writes.saved_not_read`: the write committed and the call then failed. It carries what the
    /// write touched, so the session reloads it. `WorkspaceSession.saving` turns it into
    /// `CatalogSavedWithoutRow`.
    case savedNotRead(effects: CatalogWriteEffects)

    /// The wire code of `.savedNotRead`.
    static let savedNotReadCode = "writes.saved_not_read"
    /// Non-zero status that could not be decoded as Error (e.g. malloc failure).
    case failed(status: Int32)
}

/// A write saved, but its reply was lost, so the caller has no row. `WorkspaceSession.saving`
/// throws it after it reloaded what the write touched and toasted; a save point's top catch closes
/// its editor as saved and uses no row.
struct CatalogSavedWithoutRow: Error, Equatable {}

extension CatalogWriteEffects {
    /// The effects the engine sent: a write reply's `effects`, or a `writes.saved_not_read` error's.
    init(_ effects: Provenencia_Engine_V1_WriteEffects) {
        self.init(
            handles: effects.handles,
            evidenceGraphs: effects.evidenceGraphs,
            patchedEvidenceGraphs: effects.patchedEvidenceGraphs,
            reads: effects.reads.compactMap { entry in
                CatalogRead(rawValue: entry.read).map { CatalogWriteEffectsRead(read: $0, ids: entry.ids) }
            },
            lists: Set(effects.lists.compactMap(CatalogList.init(rawValue:))),
            structure: effects.structure,
            summaryHandles: effects.summaryHandles,
            handleScopes: effects.handleScopes,
            sourceScopes: effects.sourceScopes,
            deleted: effects.deleted.compactMap { entry in
                CatalogDeletedEntity(rawValue: entry.entity).map { CatalogWriteEffectsDeleted(entity: $0, ids: entry.ids) }
            },
            activity: CatalogActivity(revision: effects.revision, at: effects.revisionAt)
        )
    }
}

extension CoreInvokeError {
    /// The engine's error code, or nil for a failure that carried none. The one read of a coded
    /// error: a caller that matches on the code reads this, not the case.
    var code: String? {
        switch self {
        case .coded(_, let code, _, _): code
        case .savedNotRead: Self.savedNotReadCode
        case .failed: nil
        }
    }

    /// The coded error's params, `[]` for a failure that carried none. A caller reads params
    /// through this, not the case.
    var params: [String] {
        switch self {
        case .coded(_, _, _, let params): params
        case .savedNotRead, .failed: []
        }
    }

    /// The code when it is one the client branches on.
    var engineCode: EngineErrorCode? {
        code.flatMap(EngineErrorCode.init(wire:))
    }

    /// True for `sourcemetadata.invalid`, the engine's refusal of a metadata value.
    var isMetadataRefusal: Bool { engineCode == .sourceMetadataInvalid }

    /// The field a `sourcemetadata.invalid` refusal names (its first param), or nil for any other
    /// error or a refusal that names none.
    var refusedMetadataFieldID: String? { isMetadataRefusal ? params.first : nil }
}

extension CoreInvokeError {
    /// The error a status 1 payload carries: `.savedNotRead` for `writes.saved_not_read`, `.coded`
    /// for any other code, `.failed` for a payload that is not an `Error` or has no code.
    static func decoded(status: Int32, payload: Data) -> CoreInvokeError {
        guard let decoded = try? Provenencia_Engine_V1_Error(serializedBytes: payload), !decoded.code.isEmpty else {
            return .failed(status: status)
        }
        if EngineErrorCode(wire: decoded.code) == .writesSavedNotRead {
            return .savedNotRead(effects: CatalogWriteEffects(decoded.effects))
        }
        return .coded(status: status, code: decoded.code, kind: CoreErrorKind(decoded.kind), params: decoded.params)
    }
}

extension CoreInvokeError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .coded(_, let code, _, let params):
            return L10n.Errors.message(code: code, params: params)
        case .savedNotRead:
            return L10n.Errors.message(code: Self.savedNotReadCode, params: [])
        case .failed:
            return L10n.string(L10n.Errors.unknown)
        }
    }
}

enum CoreMethod {
    static let getInstallIdentity = Int32(Provenencia_Engine_V1_Method.getInstallIdentity.rawValue)
    static let completeOnboarding = Int32(Provenencia_Engine_V1_Method.completeOnboarding.rawValue)
    static let getActiveProject = Int32(Provenencia_Engine_V1_Method.getActiveProject.rawValue)
    static let openProject = Int32(Provenencia_Engine_V1_Method.openProject.rawValue)
    static let removeActiveProject = Int32(Provenencia_Engine_V1_Method.removeActiveProject.rawValue)
    static let listProjectUsers = Int32(Provenencia_Engine_V1_Method.listProjectUsers.rawValue)
    static let signOut = Int32(Provenencia_Engine_V1_Method.signOut.rawValue)
    static let getProjectInfo = Int32(Provenencia_Engine_V1_Method.getProjectInfo.rawValue)
    static let listSources = Int32(Provenencia_Engine_V1_Method.listSources.rawValue)
    static let getSourceWorkspace = Int32(Provenencia_Engine_V1_Method.getSourceWorkspace.rawValue)
    static let createSource = Int32(Provenencia_Engine_V1_Method.createSource.rawValue)
    static let copySource = Int32(Provenencia_Engine_V1_Method.copySource.rawValue)
    static let listEvidenceGraphs = Int32(Provenencia_Engine_V1_Method.listEvidenceGraphs.rawValue)
    static let createEvidenceGraph = Int32(Provenencia_Engine_V1_Method.createEvidenceGraph.rawValue)
    static let updateEvidenceGraph = Int32(Provenencia_Engine_V1_Method.updateEvidenceGraph.rawValue)
    static let deleteEvidenceGraph = Int32(Provenencia_Engine_V1_Method.deleteEvidenceGraph.rawValue)
    static let getEvidenceGraphUnlinkImpact = Int32(Provenencia_Engine_V1_Method.getEvidenceGraphUnlinkImpact.rawValue)
    static let getSourceMoveImpact = Int32(Provenencia_Engine_V1_Method.getSourceMoveImpact.rawValue)
    static let moveToSource = Int32(Provenencia_Engine_V1_Method.moveToSource.rawValue)
    static let updateSource = Int32(Provenencia_Engine_V1_Method.updateSource.rawValue)
    static let addSourceNote = Int32(Provenencia_Engine_V1_Method.addSourceNote.rawValue)
    static let updateSourceNote = Int32(Provenencia_Engine_V1_Method.updateSourceNote.rawValue)
    static let deleteSourceNote = Int32(Provenencia_Engine_V1_Method.deleteSourceNote.rawValue)
    static let setMetadata = Int32(Provenencia_Engine_V1_Method.setMetadata.rawValue)
    static let clearMetadata = Int32(Provenencia_Engine_V1_Method.clearMetadata.rawValue)
    static let dismissMetadataSuggestion = Int32(Provenencia_Engine_V1_Method.dismissMetadataSuggestion.rawValue)
    static let reorderMetadata = Int32(Provenencia_Engine_V1_Method.reorderMetadata.rawValue)
    static let createArtifact = Int32(Provenencia_Engine_V1_Method.createArtifact.rawValue)
    static let updateArtifact = Int32(Provenencia_Engine_V1_Method.updateArtifact.rawValue)
    static let ingestArtifactFile = Int32(Provenencia_Engine_V1_Method.ingestArtifactFile.rawValue)
    static let listSourceCredibilityGrades = Int32(Provenencia_Engine_V1_Method.listSourceCredibilityGrades.rawValue)
    static let upsertSourceCredibilityAssessment = Int32(Provenencia_Engine_V1_Method.upsertSourceCredibilityAssessment.rawValue)
    static let listSourceTypes = Int32(Provenencia_Engine_V1_Method.listSourceTypes.rawValue)
    static let createSourceType = Int32(Provenencia_Engine_V1_Method.createSourceType.rawValue)
    static let copySourceType = Int32(Provenencia_Engine_V1_Method.copySourceType.rawValue)
    static let getCitationFormats = Int32(Provenencia_Engine_V1_Method.getCitationFormats.rawValue)
    static let getProvenanceRecords = Int32(Provenencia_Engine_V1_Method.getProvenanceRecords.rawValue)
    static let renderCitationPreview = Int32(Provenencia_Engine_V1_Method.renderCitationPreview.rawValue)
    static let listCitationPlaceholders = Int32(Provenencia_Engine_V1_Method.listCitationPlaceholders.rawValue)
    static let listMetadataFields = Int32(Provenencia_Engine_V1_Method.listMetadataFields.rawValue)
    static let createMetadataField = Int32(Provenencia_Engine_V1_Method.createMetadataField.rawValue)
    static let updateMetadataField = Int32(Provenencia_Engine_V1_Method.updateMetadataField.rawValue)
    static let deleteMetadataField = Int32(Provenencia_Engine_V1_Method.deleteMetadataField.rawValue)
    static let updateSourceType = Int32(Provenencia_Engine_V1_Method.updateSourceType.rawValue)
    static let deleteSourceType = Int32(Provenencia_Engine_V1_Method.deleteSourceType.rawValue)
    static let listTypeSuggestions = Int32(Provenencia_Engine_V1_Method.listTypeSuggestions.rawValue)
    static let assignTypeField = Int32(Provenencia_Engine_V1_Method.assignTypeField.rawValue)
    static let removeTypeField = Int32(Provenencia_Engine_V1_Method.removeTypeField.rawValue)
    static let getWorkspaceNavCounts = Int32(Provenencia_Engine_V1_Method.getWorkspaceNavCounts.rawValue)
    static let closeCatalogSession = Int32(Provenencia_Engine_V1_Method.closeCatalogSession.rawValue)
    static let setSourceCover = Int32(Provenencia_Engine_V1_Method.setSourceCover.rawValue)
    static let setSourceDate = Int32(Provenencia_Engine_V1_Method.setSourceDate.rawValue)
    static let setSourcePublic = Int32(Provenencia_Engine_V1_Method.setSourcePublic.rawValue)
    static let getMetadataBoard = Int32(Provenencia_Engine_V1_Method.getMetadataBoard.rawValue)
    static let getDraftMetadataBoard = Int32(Provenencia_Engine_V1_Method.getDraftMetadataBoard.rawValue)
    static let searchCatalog = Int32(Provenencia_Engine_V1_Method.searchCatalog.rawValue)
    static let createSubject = Int32(Provenencia_Engine_V1_Method.createSubject.rawValue)
    static let updateSubject = Int32(Provenencia_Engine_V1_Method.updateSubject.rawValue)
    static let deleteSubject = Int32(Provenencia_Engine_V1_Method.deleteSubject.rawValue)
    static let listSubjects = Int32(Provenencia_Engine_V1_Method.listSubjects.rawValue)
    static let setSubjectPosition = Int32(Provenencia_Engine_V1_Method.setSubjectPosition.rawValue)
    static let listSubjectPositions = Int32(Provenencia_Engine_V1_Method.listSubjectPositions.rawValue)
    static let createProperty = Int32(Provenencia_Engine_V1_Method.createProperty.rawValue)
    static let updateProperty = Int32(Provenencia_Engine_V1_Method.updateProperty.rawValue)
    static let deleteProperty = Int32(Provenencia_Engine_V1_Method.deleteProperty.rawValue)
    static let listPropertyTerms = Int32(Provenencia_Engine_V1_Method.listPropertyTerms.rawValue)
    static let createPropertyTerm = Int32(Provenencia_Engine_V1_Method.createPropertyTerm.rawValue)
    static let assignSubjectTypeProperty = Int32(Provenencia_Engine_V1_Method.assignSubjectTypeProperty.rawValue)
    static let removeSubjectTypeProperty = Int32(Provenencia_Engine_V1_Method.removeSubjectTypeProperty.rawValue)
    static let listConnectRules = Int32(Provenencia_Engine_V1_Method.listConnectRules.rawValue)
    static let createCitedBridge = Int32(Provenencia_Engine_V1_Method.createCitedBridge.rawValue)
    static let createCitationWithObservations = Int32(Provenencia_Engine_V1_Method.createCitationWithObservations.rawValue)
    static let addObservationsToCitation = Int32(Provenencia_Engine_V1_Method.addObservationsToCitation.rawValue)
    static let listObservationsByEvidenceGraph = Int32(Provenencia_Engine_V1_Method.listObservationsByEvidenceGraph.rawValue)
    static let getCitation = Int32(Provenencia_Engine_V1_Method.getCitation.rawValue)
    static let citationCountsByEvidenceGraph = Int32(Provenencia_Engine_V1_Method.citationCountsByEvidenceGraph.rawValue)
    static let listCitationsByArtifact = Int32(Provenencia_Engine_V1_Method.listCitationsByArtifact.rawValue)
    static let updateCitation = Int32(Provenencia_Engine_V1_Method.updateCitation.rawValue)
    static let updateObservation = Int32(Provenencia_Engine_V1_Method.updateObservation.rawValue)
    static let deleteObservation = Int32(Provenencia_Engine_V1_Method.deleteObservation.rawValue)
    static let moveObservation = Int32(Provenencia_Engine_V1_Method.moveObservation.rawValue)
    static let getPropertiesWorkspace = Int32(Provenencia_Engine_V1_Method.getPropertiesWorkspace.rawValue)
    static let listEvidenceGraphProgress = Int32(Provenencia_Engine_V1_Method.listEvidenceGraphProgress.rawValue)
    static let getEvidenceGraphProgress = Int32(Provenencia_Engine_V1_Method.getEvidenceGraphProgress.rawValue)
    static let getDeleteImpact = Int32(Provenencia_Engine_V1_Method.getDeleteImpact.rawValue)
    static let getUsedBy = Int32(Provenencia_Engine_V1_Method.getUsedBy.rawValue)
    static let deleteSource = Int32(Provenencia_Engine_V1_Method.deleteSource.rawValue)
    static let deleteArtifact = Int32(Provenencia_Engine_V1_Method.deleteArtifact.rawValue)
    static let deleteCitation = Int32(Provenencia_Engine_V1_Method.deleteCitation.rawValue)
    static let unpromoteSubject = Int32(Provenencia_Engine_V1_Method.unpromoteSubject.rawValue)
    static let getUnpromoteImpact = Int32(Provenencia_Engine_V1_Method.getUnpromoteImpact.rawValue)
    static let setPreferredLikeness = Int32(Provenencia_Engine_V1_Method.setPreferredLikeness.rawValue)
    static let setResearchLabel = Int32(Provenencia_Engine_V1_Method.setResearchLabel.rawValue)
    static let listSubjectMemberships = Int32(Provenencia_Engine_V1_Method.listSubjectMemberships.rawValue)
    static let getConclusionDetail = Int32(Provenencia_Engine_V1_Method.getConclusionDetail.rawValue)
    static let listPersonClaims = Int32(Provenencia_Engine_V1_Method.listPersonClaims.rawValue)
    static let getPersonFamily = Int32(Provenencia_Engine_V1_Method.getPersonFamily.rawValue)
    static let listPersonEvents = Int32(Provenencia_Engine_V1_Method.listPersonEvents.rawValue)
    static let getPersonRecordLinks = Int32(Provenencia_Engine_V1_Method.getPersonRecordLinks.rawValue)
    static let getOpenHref = Int32(Provenencia_Engine_V1_Method.getOpenHref.rawValue)
    static let listConclusionSummaries = Int32(Provenencia_Engine_V1_Method.listConclusionSummaries.rawValue)
    static let listEvidenceGraphEventTitles = Int32(Provenencia_Engine_V1_Method.listEvidenceGraphEventTitles.rawValue)
    static let proposePromoteGraphAlignment = Int32(Provenencia_Engine_V1_Method.proposePromoteGraphAlignment.rawValue)
    static let applyPromoteGraphAlignment = Int32(Provenencia_Engine_V1_Method.applyPromoteGraphAlignment.rawValue)
    static let getNameFormat = Int32(Provenencia_Engine_V1_Method.getNameFormat.rawValue)
}

func provenenciaInvoke(method: Int32, request: Data) throws -> Data {
    var outPtr: UnsafeMutablePointer<UInt8>?
    var outLen: Int = 0
    let status: Int32 = request.withUnsafeBytes { raw in
        let inPtr = raw.bindMemory(to: UInt8.self).baseAddress
        return provenencia_call(method, inPtr, request.count, &outPtr, &outLen)
    }
    defer {
        if let outPtr {
            provenencia_free(UnsafeMutableRawPointer(outPtr))
        }
    }
    if status != 0 {
        if status == 1, let outPtr, outLen > 0 {
            throw CoreInvokeError.decoded(status: status, payload: Data(bytes: outPtr, count: outLen))
        }
        throw CoreInvokeError.failed(status: status)
    }
    guard let outPtr, outLen > 0 else {
        return Data()
    }
    return Data(bytes: outPtr, count: outLen)
}

func provenenciaCall<Request: Message & Sendable, Response: Message & Sendable>(
    method: Int32,
    request: Request
) async throws -> Response {
    try await Task.detached {
        let out = try provenenciaInvoke(method: method, request: try request.serializedData())
        return try Response(serializedBytes: out)
    }.value
}
