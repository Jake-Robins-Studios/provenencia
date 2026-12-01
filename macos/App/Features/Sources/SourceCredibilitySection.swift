import Foundation
import Observation

/// The credibility assessment being edited: the chosen grade and its argument.
struct SourceCredibilityDraft: Equatable {
    var key: String
    var argument: String
}

/// Credibility assessment (grade chips + argument) for the Source page.
/// Saved values derive from the workspace; the chips and the argument edit a draft
/// until Save, and a reload of the page does not end it.
@MainActor
@Observable
final class SourceCredibilitySection {
    /// Always has a saved value (Standard, empty, when no assessment is saved), so the first chip
    /// or keystroke opens it.
    let draft: PVInlineDraft<SourceCredibilityDraft>

    private let context: SourcePageContext

    init(context: SourcePageContext) {
        self.context = context
        draft = PVInlineDraft(
            saved: { [context] _ in
                let saved = context.workspace?.credibility
                return SourceCredibilityDraft(
                    key: saved?.gradeKey ?? CatalogCredibility.standard,
                    argument: saved?.argument ?? ""
                )
            },
            differs: {
                $0.key != $1.key
                    || $0.argument.trimmingCharacters(in: .whitespacesAndNewlines)
                    != $1.argument.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        )
    }

    var grades: [CatalogCredibilityGrade] { context.grades }

    var isSaving: Bool { draft.isSaving }

    /// The draft's entry on the window's list of unsaved work.
    var unsavedEntries: [PVUnsavedAsked] {
        [draft.unsavedEntry(label: { L10n.string(L10n.Sources.unsavedCredibility) })]
    }

    /// The grade key the chips show: the draft's, else the saved one (Standard with no assessment).
    var selectedKey: String { draft.current?.key ?? CatalogCredibility.standard }

    /// The argument the editor shows; setting it types into the draft.
    var argument: String {
        get { draft.current?.argument ?? "" }
        set { draft.current?.argument = newValue }
    }

    /// Saved grade key; defaults to Standard when no assessment row.
    var savedKey: String {
        context.workspace?.credibility?.gradeKey ?? CatalogCredibility.standard
    }

    var savedArgument: String { context.workspace?.credibility?.argument ?? "" }

    var hasSavedAssessment: Bool { context.workspace?.credibility != nil }

    /// Grade shown in the chips (draft selection, falling back to Standard).
    var displayedGrade: CatalogCredibilityGrade? {
        grades.first { $0.key == selectedKey }
            ?? grades.first { $0.key == CatalogCredibility.standard }
            ?? grades.first
    }

    func selectDraft(key: String) {
        draft.current?.key = key
    }

    func cancel() {
        guard !isSaving else { return }
        draft.cancel()
    }

    func save() async {
        guard !isSaving else { return }
        await draft.save { value in
            guard let grade = grades.first(where: { $0.key == value.key })
                ?? displayedGrade
                ?? grades.first
            else {
                return .kept(error: nil)
            }
            let argument = value.argument.trimmingCharacters(in: .whitespacesAndNewlines)
            // Missing row + Standard + empty argument: keep display-only (no write).
            if !hasSavedAssessment, grade.key == CatalogCredibility.standard, argument.isEmpty {
                return .saved
            }
            context.clearPageError()
            do {
                let (assessment, effects) = try await context.store.upsertSourceCredibilityAssessment(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    sourceID: context.sourceID,
                    gradeID: grade.id,
                    argument: argument
                )
                context.workspace?.credibility = assessment
                context.applyWrite(effects)
                return .saved
            } catch {
                context.showFailure(error)
                return .kept(error: nil)
            }
        }
    }
}
