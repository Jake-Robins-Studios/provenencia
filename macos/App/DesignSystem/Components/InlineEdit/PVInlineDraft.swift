import SwiftUI

/// The draft behind an editor (`PVInlineEdit`, a text area with Save and Cancel, or a form such as the
/// Metadata field page's): the value being typed, whether the editor is open, whether its save is running, and its error. It lives in
/// the section model that owns the editor, never in view state, so a reload of the saved value
/// does not end it: a draft ends only by its own Save or Cancel.
///
/// It reads the saved value live through `saved` and keeps no copy, so a closed draft shows what
/// is saved now, and nothing re-seeds an open one. It draws nothing and knows values and closures
/// only. A row draft (one note of many) carries its row id in `Value`: `saved` looks the row up
/// by it, and a draft whose row is gone (`saved` returns nil) reads as closed and not dirty.
@MainActor
@Observable
final class PVInlineDraft<Value: Equatable> {
    /// How a save ended when it kept the draft open: the message it showed, if any.
    struct SaveFailure: Equatable {
        let message: String?
    }

    /// The text being typed; nil while closed.
    private(set) var value: Value?
    /// What Begin opened on. Written only by `begin` and `close`, so typing never touches it: a row
    /// draft finds its row by it.
    private(set) var opened: Value?
    private(set) var isSaving = false
    /// How the last save ended when it kept the draft open: set by every `.kept`, an empty note
    /// included; cleared by typing, Begin, close and the next save.
    private(set) var saveFailure: SaveFailure?
    /// What the last save said went wrong; cleared by typing, Begin and close.
    var error: String? {
        get { saveFailure?.message }
        set { saveFailure = newValue.map(SaveFailure.init) }
    }
    /// Bumped by `show()`; the editor's view scrolls into view and takes focus when it changes.
    private(set) var showRequest = 0
    /// Raised by each refusal; the page's view announces on it.
    private(set) var refusalCount = 0

    /// The saved value for `opened` (nil while closed), read live; nil when its row is gone.
    @ObservationIgnored private let saved: @MainActor (_ open: Value?) -> Value?
    @ObservationIgnored private let differs: @MainActor (Value, Value) -> Bool

    init(
        saved: @escaping @MainActor (_ open: Value?) -> Value?,
        differs: @escaping @MainActor (Value, Value) -> Bool = { $0 != $1 }
    ) {
        self.saved = saved
        self.differs = differs
    }

    /// Open on a row that still exists.
    var isOpen: Bool {
        guard let opened else { return false }
        return saved(opened) != nil
    }

    /// Open, and its text differs from what is saved.
    var isDirty: Bool {
        guard let opened, let value, let savedValue = saved(opened) else { return false }
        return differs(value, savedValue)
    }

    /// What the editor shows: the draft while open, else the saved value. Setting it clears
    /// `error`; on a closed draft it is a Begin. Setting nil does nothing.
    var current: Value? {
        get { isOpen ? value : saved(nil) }
        set {
            guard let newValue else { return }
            if isOpen {
                value = newValue
                error = nil
            } else {
                begin(with: newValue)
            }
        }
    }

    /// A binding over `current` for an editor, showing `fallback` when there is nothing to show.
    func binding(else fallback: Value) -> Binding<Value> {
        Binding(
            get: { self.current ?? fallback },
            set: { self.current = $0 }
        )
    }

    /// Opens on `start`, or on the saved value when none is given. Nothing opens when there is
    /// neither. Clears `error`.
    func begin(with start: Value? = nil) {
        guard let start = start ?? saved(nil) else { return }
        opened = start
        value = start
        error = nil
    }

    /// Ends the draft by the researcher's choice; a save in flight is let finish.
    func cancel() {
        guard !isSaving else { return }
        close()
    }

    /// Closes the draft whatever it holds.
    func close() {
        value = nil
        opened = nil
        error = nil
    }

    /// Asks the editor to scroll into view and take focus.
    func show() {
        showRequest += 1
    }

    /// What this draft would lose: `.saving` while a save runs, else `.dirty` while it differs
    /// from what is saved; nil when it holds nothing. `unsavedEntry(label:)` reads it too.
    private var unsavedState: PVUnsavedState? {
        .of(saving: isSaving, dirty: isDirty)
    }

    /// Refuses an action that would open another editor in this one's place: when the draft is
    /// dirty or saving it shows the editor, raises `refusalCount` and returns true.
    func refuseReplacement() -> Bool {
        guard unsavedState != nil else { return false }
        show()
        refusalCount += 1
        return true
    }

    enum Outcome {
        /// The write took; the draft closes.
        case saved
        /// The draft stays open; `error` is what to show, or nil to show none (the page banner has it).
        case kept(error: String?)
    }

    /// Runs `write` on the open draft (nothing when closed or already saving), with `isSaving`
    /// true around it. `.saved` closes the draft, unless what is typed now differs from the value
    /// written (typed during the save): then it stays open and dirty, with no error.
    /// `.kept(error:)` keeps it open with `error` set.
    func save(_ write: @MainActor (Value) async -> Outcome) async {
        guard !isSaving, isOpen, let value else { return }
        isSaving = true
        saveFailure = nil
        defer { isSaving = false }
        switch await write(value) {
        case .saved:
            if let typed = self.value, differs(typed, value) { return }
            close()
        case .kept(let error):
            saveFailure = SaveFailure(message: error)
        }
    }

    /// The draft's entry on the window's list of unsaved work: `.saving` while a save runs, else
    /// `.dirty` while it differs from what is saved. Discard closes it; Keep editing shows it.
    func unsavedEntry(label: @escaping @MainActor () -> String) -> PVUnsavedAsked {
        PVUnsavedAsked(
            state: { [weak self] in
                guard let self else { return nil }
                return unsavedState
            },
            label: label,
            discard: { [weak self] in self?.close() },
            show: { [weak self] in self?.show() },
            saveFailed: { [weak self] in self?.saveFailure != nil }
        )
    }
}

extension PVInlineDraft where Value == String {
    /// Whether two texts differ once trimmed, as a Save treats them. Every text-bearing draft
    /// passes it (or builds on it) as its `differs`.
    nonisolated static func textDiffers(_ a: String, _ b: String) -> Bool {
        a.trimmingCharacters(in: .whitespacesAndNewlines)
            != b.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A text draft over one saved string: dirty when the trimmed text differs, as a Save treats it.
    static func text(saved: @escaping @MainActor () -> String?) -> PVInlineDraft<String> {
        PVInlineDraft<String>(saved: { _ in saved() }, differs: textDiffers)
    }
}
