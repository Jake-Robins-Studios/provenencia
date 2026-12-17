import Foundation
import Observation

/// Citation-row fields and the citation-only Save command.
@MainActor
@Observable
final class CitationFieldsDraft {
    struct Values: Equatable {
        var locator: CitationLocatorDraft = .artifactOnly()
        var transcription: String = ""
        var transcriptionUncertain: Bool = false
        var transcriptionNote: String = ""
        var description: String = ""
    }

    var values = Values()
    var baseline = Values()
    var error: String?
    var isSaving = false
    /// True when the last save ended with an error; `error` also carries delete errors.
    private(set) var saveFailed = false

    var locator: CitationLocatorDraft {
        get { values.locator }
        set { values.locator = newValue }
    }

    var transcription: String {
        get { values.transcription }
        set { values.transcription = newValue }
    }

    var transcriptionUncertain: Bool {
        get { values.transcriptionUncertain }
        set { values.transcriptionUncertain = newValue }
    }

    var transcriptionNote: String {
        get { values.transcriptionNote }
        set { values.transcriptionNote = newValue }
    }

    var description: String {
        get { values.description }
        set { values.description = newValue }
    }

    var isDirty: Bool { values != baseline }

    private weak var context: CitationComposerContext?

    var citationID: String? { context?.citationID }

    func attach(_ context: CitationComposerContext) {
        self.context = context
    }

    func replace(from citation: CatalogCitation) {
        values = Values(
            locator: CitationLocatorDraft.decode(citation.locatorJSON),
            transcription: citation.transcription,
            transcriptionUncertain: citation.transcriptionUncertain,
            transcriptionNote: citation.transcriptionNote,
            description: citation.description
        )
        baseline = values
        error = nil
        saveFailed = false
    }

    func resetBlank(keepLocator: Bool = false) {
        let locator = keepLocator ? values.locator : CitationLocatorDraft.artifactOnly()
        values = Values(locator: locator)
        baseline = values
        error = nil
        saveFailed = false
    }

    /// Forgets a failed save once other work starts: the flag describes only the save it covers.
    func clearSaveFailure() {
        saveFailed = false
    }

    func captureBaseline() {
        baseline = values
        error = nil
        saveFailed = false
    }

    func revert() {
        values = baseline
        error = nil
        saveFailed = false
    }

    /// Saves the open Citation, or creates it on a first save. True when the write went through
    /// and a Citation is open; false when another save runs or an error is shown. `metadata` is the
    /// new Citation's draft board, written with it on a first save.
    @discardableResult
    func saveCitation(metadata: CatalogMetadataDraft? = nil) async -> Bool {
        guard !isSaving, let context else { return false }
        isSaving = true
        defer { isSaving = false }
        error = nil
        saveFailed = false
        do {
            if let citationID = context.citationID {
                let updated = try await context.session.saving {
                    try await context.store.updateCitation(
                        projectDir: context.projectDir,
                        userID: context.userID,
                        citationID: citationID,
                        locatorJSON: locator.encodeJSON(),
                        transcription: transcription,
                        description: description,
                        transcriptionUncertain: transcriptionUncertain,
                        transcriptionNote: transcriptionNote
                    )
                }
                captureBaseline()
                context.applyWrite(updated.1)
            } else {
                let creating = context.citationID?.isEmpty != false
                _ = try await context.ensureCitationID(values, metadata: metadata)
                if creating { captureBaseline() }
            }
        } catch is CitationComposerNeedArtifact {
            error = L10n.string(L10n.CitationComposer.needArtifact)
            saveFailed = true
        } catch {
            self.error = L10n.Errors.message(for: error)
            saveFailed = true
        }
        return error == nil && context.citationID != nil
    }
}
