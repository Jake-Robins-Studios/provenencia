import Foundation
import Observation

/// Title, type, and description edit flows for the Source page. Each field is a
/// `PVInlineDraft` that a reload of the page does not end; all three share one
/// `updateSource` write, so their saves never overlap. The header's date dialog and Private
/// switch live here too.
@MainActor
@Observable
final class SourceIdentitySection {
    let titleDraft: PVInlineDraft<String>
    /// The picked type id; blank while the picker is open and nothing is picked.
    let typeDraft: PVInlineDraft<String>
    let descriptionDraft: PVInlineDraft<String>

    /// True while any of the three saves runs: one write sends all three fields, so the editors
    /// stay disabled and a second save is refused until it finishes.
    var isSaving: Bool { titleDraft.isSaving || typeDraft.isSaving || descriptionDraft.isSaving }

    /// The Source date dialog while it is open.
    var dateForm: SourceDateFormModel?

    /// The value the Private switch shows while its write runs; nil at rest.
    private(set) var pendingPrivate: Bool?

    private let context: SourcePageContext

    init(context: SourcePageContext) {
        self.context = context
        titleDraft = .text { [context] in context.workspace?.source.title }
        typeDraft = PVInlineDraft(
            saved: { [context] _ in context.workspace?.source.sourceTypeID },
            differs: { !$0.isEmpty && $0 != $1 }
        )
        descriptionDraft = .text { [context] in context.workspace?.source.description }
    }

    /// The drafts' entries on the window's list of unsaved work, in page order.
    var unsavedEntries: [PVUnsavedAsked] {
        [
            titleDraft.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedTitle) }),
            typeDraft.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedType) }),
            descriptionDraft.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedDescription) }),
        ]
    }

    // MARK: Saved values (derived from the workspace)

    var title: String { context.workspace?.source.title ?? "" }

    var description: String { context.workspace?.source.description ?? "" }

    var sourceTypeID: String { context.workspace?.source.sourceTypeID ?? "" }

    var types: [CatalogSourceType] { context.types }

    /// Resting type label from committed `sourceTypeID`.
    var typeLabel: String {
        types.label(forTypeID: sourceTypeID) ?? ""
    }

    var typeComboOptions: [PVComboBoxOption] {
        SourceTypeComboRow.options(for: types)
    }

    // MARK: Date and Private

    /// The flag before Add published date: the Source has no answer for a date its type's citations need
    /// (`.required`, or `.possiblyRequired` with an alternative); nil otherwise. Reads the workspace, so a
    /// save or a type change that re-reads it moves the flag.
    var dateFlag: MetadataBoardMarkKind? {
        guard let workspace = context.workspace else { return nil }
        let kind = workspace.dateRequirement?.markKind(hasValue: SourceDateText.answered(workspace.source))
        return kind == .required || kind == .possiblyRequired ? kind : nil
    }

    /// Opens the Source date dialog on the Source's saved date and mark.
    func openDate() {
        guard let source = context.source else { return }
        dateForm = SourceDateFormModel(context: context, initial: source.date, initialMark: source.dateMark)
    }

    /// Flips Private. The switch shows `isPrivate` and is disabled while the write runs; a
    /// failure puts the saved value back and shows the page's titled error.
    func setPrivate(_ isPrivate: Bool) async {
        guard pendingPrivate == nil, let current = context.source, current.isPublic == isPrivate else { return }
        pendingPrivate = isPrivate
        defer { pendingPrivate = nil }
        context.clearPageError()
        do {
            let (updated, effects) = try await context.session.saving {
                try await context.store.setSourcePublic(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    sourceID: context.sourceID,
                    isPublic: !isPrivate
                )
            }
            context.applySource(updated, effects: effects)
        } catch is CatalogSavedWithoutRow {
            // Saved: the session reloaded the page, which shows the new switch.
        } catch {
            context.showFailure(
                error,
                title: L10n.string(L10n.Sources.privateFailedTitle),
                wrap: { L10n.Sources.privateFailedMessage(detail: $0) }
            )
        }
    }

    // MARK: Title

    func beginEditTitle() {
        titleDraft.begin()
    }

    func cancelEditTitle() {
        guard !isSaving else { return }
        titleDraft.cancel()
    }

    func saveTitle() async {
        guard !isSaving else { return }
        await titleDraft.save { value in
            await save(
                title: value.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                sourceTypeID: sourceTypeID
            )
        }
    }

    // MARK: Type

    func beginEditType() {
        // Blank the picker so the researcher can type immediately; Cancel
        // closes the draft, and the pill shows the saved type again.
        typeDraft.begin(with: "")
    }

    func cancelEditType() {
        guard !isSaving else { return }
        typeDraft.cancel()
    }

    func saveType() async {
        guard !isSaving else { return }
        await typeDraft.save { value in
            await save(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                sourceTypeID: value.isEmpty ? sourceTypeID : value
            )
        }
    }

    // MARK: Description

    func beginEditDescription() {
        descriptionDraft.begin()
    }

    func cancelEditDescription() {
        guard !isSaving else { return }
        descriptionDraft.cancel()
    }

    func saveDescription() async {
        guard !isSaving else { return }
        await descriptionDraft.save { value in
            await save(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: value.trimmingCharacters(in: .whitespacesAndNewlines),
                sourceTypeID: sourceTypeID
            )
        }
    }

    /// Shared `updateSource` write used by title / type / description saves. `.saved` on success
    /// or no change; `.kept` with the localized message when the title is empty or the write
    /// fails (nil message when the Source is gone and the page is leaving).
    private func save(
        title: String, description: String, sourceTypeID: String
    ) async -> PVInlineDraft<String>.Outcome {
        if title.isEmpty {
            return .kept(error: L10n.string(L10n.Sources.pageTitleRequired))
        }
        guard let current = context.workspace?.source else { return .saved }
        if title == current.title,
           description == current.description,
           sourceTypeID == current.sourceTypeID
        {
            return .saved
        }
        context.clearPageError()
        do {
            let (updated, effects) = try await context.session.saving {
                try await context.store.updateSource(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    sourceID: context.sourceID,
                    sourceTypeID: sourceTypeID,
                    title: title,
                    description: description
                )
            }
            context.applySource(updated, effects: effects, typeChanged: sourceTypeID != current.sourceTypeID)
            return .saved
        } catch is CatalogSavedWithoutRow {
            return .saved
        } catch {
            return .kept(error: context.fail(error))
        }
    }
}
