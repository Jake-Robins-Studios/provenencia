import Testing
@testable import Provenencia

@MainActor
struct PVInlineDraftTests {
    private struct Row: Equatable {
        var id: String
        var body: String
    }

    /// A text draft over a saved string the test can change.
    private final class Saved {
        var text: String? = "a"
    }

    private func textDraft(_ saved: Saved) -> PVInlineDraft<String> {
        .text { saved.text }
    }

    /// T-9 (AC-1.6, D-9).
    @Test func aKeptSaveReportsFailed() async {
        let saved = Saved()
        let draft = textDraft(saved)
        let entry = draft.unsavedEntry(label: { "x" })
        draft.begin()
        draft.current = "b"
        #expect(!entry.saveFailed())

        await draft.save { _ in .kept(error: nil) }
        #expect(entry.saveFailed())
        #expect(draft.error == nil)
        draft.current = "bc"
        #expect(!entry.saveFailed())

        await draft.save { _ in .kept(error: "bad") }
        #expect(entry.saveFailed())
        #expect(draft.error == "bad")
        draft.error = nil
        #expect(!entry.saveFailed())

        await draft.save { _ in .saved }
        #expect(!entry.saveFailed())
    }

    @Test func closedShowsSavedAndIsClean() {
        let saved = Saved()
        let draft = textDraft(saved)
        #expect(draft.current == "a")
        #expect(!draft.isOpen)
        #expect(!draft.isDirty)
        #expect(draft.unsavedEntry(label: { "x" }).state() == nil)
    }

    @Test func beginEditAndCancel() {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.error = "old"
        draft.current = "b"
        #expect(draft.isOpen)
        #expect(draft.isDirty)
        #expect(draft.error == nil)
        draft.cancel()
        #expect(!draft.isOpen)
        #expect(draft.current == "a")
    }

    @Test func savedChangeLeavesTheDraft() {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "b"
        saved.text = "c"
        #expect(draft.current == "b")
        #expect(draft.isDirty)
        // A closed draft follows the saved value.
        draft.close()
        #expect(draft.current == "c")
    }

    @Test func aValueChangedDuringSaveLeavesTheDraftOpen() async {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "b"
        await draft.save { written in
            saved.text = written
            draft.current = "b and more"
            return .saved
        }
        #expect(draft.isOpen)
        #expect(draft.isDirty)
        #expect(draft.current == "b and more")
        #expect(draft.error == nil)
    }

    @Test func trimmedEqualTextDuringSaveStillCloses() async {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "b"
        await draft.save { written in
            saved.text = written
            draft.current = "b  "
            return .saved
        }
        #expect(!draft.isOpen)
    }

    @Test func goneRowReadsClosed() {
        var rows = [Row(id: "n1", body: "one")]
        let draft = PVInlineDraft<Row>(saved: { open in
            guard let open else { return nil }
            return rows.first { $0.id == open.id }
        })
        draft.begin(with: Row(id: "n1", body: "Changed"))
        #expect(draft.isOpen)
        #expect(draft.isDirty)
        rows.removeAll()
        #expect(!draft.isOpen)
        #expect(!draft.isDirty)
        #expect(draft.current == nil)
        #expect(draft.unsavedEntry(label: { "x" }).state() == nil)
    }

    @Test func saveClosesOrKeeps() async {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "b"
        var savingInside = false
        await draft.save { _ in
            savingInside = draft.isSaving
            return .saved
        }
        #expect(savingInside)
        #expect(!draft.isSaving)
        #expect(!draft.isOpen)

        draft.begin()
        draft.current = "b"
        await draft.save { _ in .kept(error: "bad") }
        #expect(draft.isOpen)
        #expect(draft.error == "bad")

        // A closed draft writes nothing.
        draft.close()
        var wrote = false
        await draft.save { _ in
            wrote = true
            return .saved
        }
        #expect(!wrote)
    }

    @Test func cancelWhileSavingDoesNothing() async {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "b"
        await draft.save { _ in
            draft.cancel()
            return .kept(error: nil)
        }
        #expect(draft.isOpen)
    }

    /// T-1 (D-1).
    @Test func refusesAReplacementOnlyWhileItHoldsWork() async {
        let saved = Saved()
        let draft = textDraft(saved)
        #expect(!draft.refuseReplacement())
        #expect(draft.refusalCount == 0)

        draft.begin()
        #expect(!draft.refuseReplacement())
        #expect(draft.refusalCount == 0)

        draft.current = "b"
        let shown = draft.showRequest
        #expect(draft.refuseReplacement())
        #expect(draft.showRequest == shown + 1)
        #expect(draft.refusalCount == 1)

        // A save running refuses too, even with nothing differing once it began.
        draft.cancel()
        draft.begin()
        draft.current = "c"
        var refusedWhileSaving = false
        await draft.save { _ in
            refusedWhileSaving = draft.refuseReplacement()
            return .kept(error: nil)
        }
        #expect(refusedWhileSaving)
        #expect(draft.refusalCount == 2)

        // A row that is gone reads as closed: nothing to lose.
        var rows = [Row(id: "n1", body: "one")]
        let rowDraft = PVInlineDraft<Row>(saved: { open in
            guard let open else { return nil }
            return rows.first { $0.id == open.id }
        })
        rowDraft.begin(with: rows[0])
        rowDraft.current = Row(id: "n1", body: "typed")
        rows.removeAll()
        #expect(!rowDraft.refuseReplacement())
        #expect(rowDraft.refusalCount == 0)
    }

    @Test func trimmedTextIsNotDirty() {
        let saved = Saved()
        let draft = textDraft(saved)
        draft.begin()
        draft.current = "a "
        #expect(!draft.isDirty)
        #expect(draft.unsavedEntry(label: { "x" }).state() == nil)
    }

    @Test func openedIsStableWhileTyping() {
        let rows = [Row(id: "n1", body: "one")]
        let draft = PVInlineDraft<Row>(saved: { open in
            guard let open else { return nil }
            return rows.first { $0.id == open.id }
        })
        draft.begin(with: Row(id: "n1", body: "one"))
        draft.current = Row(id: "n1", body: "two")
        #expect(draft.opened == Row(id: "n1", body: "one"))
        #expect(draft.value == Row(id: "n1", body: "two"))
    }

    @Test func entryReportsAndDiscards() async {
        let saved = Saved()
        let draft = textDraft(saved)
        let entry = draft.unsavedEntry(label: { "the thing" })
        #expect(entry.label() == "the thing")
        draft.begin()
        draft.current = "b"
        #expect(entry.state() == .dirty)

        var insideSave: PVUnsavedState?
        await draft.save { _ in
            insideSave = entry.state()
            return .kept(error: nil)
        }
        #expect(insideSave == .saving)

        let before = draft.showRequest
        entry.show()
        #expect(draft.showRequest == before + 1)

        entry.discard()
        #expect(!draft.isOpen)
        #expect(entry.state() == nil)
    }
}
