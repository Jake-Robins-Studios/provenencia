/// The one step a "Discard changes?" question waits on. The owner keeps its own
/// question on screen (the sheet's close state, `PVSheetCloseState`, or the window's leave
/// check, `WorkspaceLeaveCheck`); the gate holds what to run once the answer is Discard, and
/// drops it when the answer is Keep editing.
///
/// A gate holds one step: `hold` replaces whatever was held. A step may come with a Keep editing
/// half, run when the answer is Keep editing (the window's leave check passes the copy-made toast
/// of the Source type page); the answer is `keepEditingStep()`, which hands the half out.
struct PVDiscardGate {
    private var step: (@MainActor () -> Void)?
    private var keepEditingHalf: (@MainActor () -> Void)?

    /// Holds `step` until the question is answered, and `onKeepEditing` for the Keep editing answer.
    mutating func hold(
        _ step: @escaping @MainActor () -> Void,
        onKeepEditing: (@MainActor () -> Void)? = nil
    ) {
        self.step = step
        keepEditingHalf = onKeepEditing
    }

    /// The answer was Discard: hands the held step out, once, and drops the Keep editing half.
    /// Nil when none is held.
    mutating func discard() -> (@MainActor () -> Void)? {
        defer { step = nil; keepEditingHalf = nil }
        return step
    }

    /// The answer was Keep editing: drops the held step and hands out the Keep editing half, once.
    /// Nil when none was given.
    mutating func keepEditingStep() -> (@MainActor () -> Void)? {
        defer { step = nil; keepEditingHalf = nil }
        return keepEditingHalf
    }
}
