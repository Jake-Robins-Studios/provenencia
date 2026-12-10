import Foundation
import Observation

/// State of the research label dialog (S17-14): the typed text, whether it differs from the saved
/// label, and the one `setResearchLabel` write. A Conclusion page presents it through
/// `View.researchLabelDialog`. The page sends the text as typed: the engine trims it and owns the
/// stored value.
@MainActor
@Observable
final class ResearchLabelFormModel {
    private let session: WorkspaceSession
    private let userID: String
    private let entityId: String
    /// The label when the dialog opened, as the detail sent it; empty for none.
    let saved: String
    /// The page's kind, which words the dialog's subtitle.
    let section: WorkspaceSection
    var text: String
    private(set) var isSaving = false
    var saveError: String?

    init(session: WorkspaceSession, userID: String, entityId: String, saved: String, section: WorkspaceSection) {
        self.session = session
        self.userID = userID
        self.entityId = entityId
        self.saved = saved
        self.section = section
        text = saved
    }

    /// The label exists, so the dialog edits it; else it adds one.
    var isEditing: Bool { !saved.isEmpty }

    /// Only a change beyond surrounding white space counts.
    var isDirty: Bool { PVInlineDraft<String>.textDiffers(text, saved) }

    /// One write. True when the label was saved or there was nothing to save; false keeps the dialog
    /// open with the typed text and the error.
    func save() async -> Bool {
        guard isDirty else { return true }
        isSaving = true
        defer { isSaving = false }
        saveError = nil
        do {
            let effects = try await session.saving {
                try await session.store.setResearchLabel(
                    projectDir: session.projectKey.projectDir,
                    userID: userID,
                    entityID: entityId,
                    label: text
                )
            }
            session.apply(effects)
            // The dialog spins until the page shows the new title.
            let _: CatalogConclusionDetail? = await session.readyValue(
                .conclusionDetail(project: session.projectKey, entityId: entityId)
            )
            return true
        } catch is CatalogSavedWithoutRow {
            return true
        } catch {
            saveError = L10n.string(L10n.Conclusions.researchLabelSaveError)
            return false
        }
    }
}
