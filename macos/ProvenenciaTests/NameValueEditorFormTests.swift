import Testing
@testable import Provenencia

@Suite
@MainActor
struct NameValueEditorFormTests {
    private func typed(_ form: String) -> NameValueDraft {
        var draft = NameValueDraft.empty()
        draft.form = form
        return draft
    }

    @Test func tabFromATypedFormSplitsAndLandsOnTheFirstPart() {
        var draft = typed("John Smith")
        #expect(NameValueEditorForm.tabFromForm(draft) == .split)
        #expect(draft.splitFromForm() == .applied)
        #expect(draft.parts.first?.value == "John")
    }

    @Test func tabAfterEditingFormResplitsPartsThatWereNotHandEdited() {
        var draft = typed("John Smith")
        _ = draft.splitFromForm()
        draft.form = "John Henry Smith"
        #expect(NameValueEditorForm.tabFromForm(draft) == .split)
        #expect(draft.splitFromForm() == .applied)
        #expect(draft.parts.map(\.value) == ["John", "Henry", "Smith"])
    }

    @Test func tabWithHandEditedPartsAsksAsSplitDoes() {
        var draft = typed("John Smith")
        _ = draft.splitFromForm()
        draft.setPartValue(id: draft.parts[0].id, value: "Jon")
        #expect(NameValueEditorForm.tabFromForm(draft) == .split)
        guard case .needsConfirm = draft.splitFromForm() else {
            Issue.record("Tab runs Split, which asks before replacing a hand-edited part")
            return
        }
        #expect(draft.parts[0].value == "Jon")
    }

    @Test func tabFromAnEmptyFormGoesToThePartsOrTheKeyLoop() {
        #expect(NameValueEditorForm.tabFromForm(typed("")) == nil)
        var withParts = typed("")
        _ = withParts.addPart()
        #expect(NameValueEditorForm.tabFromForm(withParts) == .firstPart)
    }

    @Test func shiftTabFromTheFirstPartReturnsToForm() {
        #expect(NameValueEditorForm.backTabFromPartValue(at: 0) == .form)
        #expect(NameValueEditorForm.backTabFromPartValue(at: 1) == nil)
    }
}
