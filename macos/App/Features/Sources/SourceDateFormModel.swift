import Foundation
import Observation

/// State of the Source date dialog: the shared date draft, whether Save will
/// clear the date, and the one `setSourceDate` write. The Source page presents
/// it through `View.sourceDateDialog`.
@MainActor
@Observable
final class SourceDateFormModel {
    /// The Source's date when the dialog opened; nil for an undated Source.
    let initial: CatalogDateValueInput?
    private var storedDraft: DateValueDraft
    private let prefill: DateValueDraft
    /// Save writes no date. Set by `clear()`; typing a date after it takes it back.
    private(set) var clears = false
    private(set) var isSaving = false
    var saveError: String?
    /// The Source's date mark when the dialog opened.
    let initialMark: CatalogValueMark?
    /// The ticked mark; Save sends it and the engine settles it against the date.
    var mark: CatalogValueMark?

    private let context: SourcePageContext

    init(context: SourcePageContext, initial: CatalogDateValueInput?, initialMark: CatalogValueMark? = nil) {
        self.context = context
        self.initial = initial
        self.initialMark = initialMark
        mark = initialMark
        let start = initial.map(DateValueDraft.init(from:)) ?? .empty()
        prefill = start
        storedDraft = start
    }

    var draft: DateValueDraft {
        get { storedDraft }
        set {
            storedDraft = newValue
            if !newValue.isBlank { clears = false }
        }
    }

    /// Compares the date by value: opening More options, or a kind, qualifier or zone with no date, is no change.
    var isDirty: Bool { clears || storedDraft.value != prefill.value || mark != initialMark }

    /// Not while saving, and: Supplied over a blank form waits for a date; Unknown saves without one (the
    /// typed date is neither sent nor checked); a cleared form, or a blank one whose mark changed, saves
    /// the removal; else the form holds a valid date.
    var canSave: Bool {
        guard !isSaving else { return false }
        if SourceDateMarks.waitsForDate(storedDraft, mark: mark) { return false }
        if SourceDateMarks.formIsOff(mark) { return true }
        if clears || (storedDraft.isBlank && mark != initialMark) { return true }
        return !storedDraft.isBlank && storedDraft.isValid
    }

    /// Empties the form and unticks both boxes so that Save removes the Source's date and mark.
    func clear() {
        SourceDateMarks.clear(date: &storedDraft, mark: &mark)
        clears = true
        saveError = nil
    }

    /// One write. True when the date was saved, or when the Source turned out to be deleted
    /// (the page is leaving); false keeps the dialog open with its draft and error.
    func save() async -> Bool {
        guard canSave else { return false }
        isSaving = true
        defer { isSaving = false }
        saveError = nil
        context.clearPageError()
        do {
            let (updated, effects) = try await context.session.saving {
                try await context.store.setSourceDate(
                    projectDir: context.projectDir,
                    userID: context.userID,
                    sourceID: context.sourceID,
                    date: clears ? nil : SourceDateMarks.sentDate(storedDraft, mark: mark),
                    mark: mark
                )
            }
            context.applySource(updated, effects: effects)
            return true
        } catch is CatalogSavedWithoutRow {
            return true
        } catch {
            guard let message = context.fail(error) else { return true }
            saveError = message
            return false
        }
    }
}
