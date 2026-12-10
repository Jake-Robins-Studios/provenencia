import Foundation
import Observation

/// State of the Add type dialog: the draft, the errors it shows and the create. A fresh model per
/// open, held by `SourceTypesModel.adding` as one optional, as `SourceCopyModel` is. It writes
/// nothing on `SourceTypesModel`: the host opens the new type's page.
@MainActor
@Observable
final class SourceTypeAddModel {
    var draft = SourceTypeDraft(label: "", description: "")
    private(set) var labelCheck = SourceTypeLabelCheck()
    var createError: String?
    private(set) var isSaving = false

    private let session: WorkspaceSession
    private let userID: String
    private let store: any GenealogyStore

    init(session: WorkspaceSession, userID: String, store: any GenealogyStore) {
        self.session = session
        self.userID = userID
        self.store = store
    }

    /// The key the engine will mint from the label.
    var key: String { draft.key }

    func editLabel(_ new: String) {
        labelCheck.edit(new, in: &draft)
    }

    var isDirty: Bool {
        !draft.trimmedLabel.isEmpty
            || !draft.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || draft.iconKey != PVMarkKey.defaultTypeMark.rawValue
    }

    var canAdd: Bool { !isSaving && draft.labelError == nil }

    /// `.saved` carries the type for the host to open; `.savedWithoutRow` closes the dialog with none.
    /// On `.failed` the dialog keeps every field.
    func create() async -> CatalogSheetSave<CatalogSourceType> {
        guard !isSaving else { return .failed }
        guard labelCheck.validate(draft) else { return .failed }
        isSaving = true
        defer { isSaving = false }
        createError = nil
        do {
            let (created, effects) = try await session.saving {
                try await store.createSourceType(
                    projectDir: session.projectKey.projectDir, userID: userID,
                    label: draft.trimmedLabel,
                    description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
                    iconKey: draft.iconKey
                )
            }
            session.apply(effects, .createdSourceType(created))
            return .saved(created)
        } catch is CatalogSavedWithoutRow {
            return .savedWithoutRow
        } catch {
            if !labelCheck.refuse(error) {
                createError = L10n.Errors.message(for: error)
            }
            return .failed
        }
    }
}
