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

    @Test func tabFromATypedFormFillsThePartsOnce() {
        var draft = typed("John Smith")
        #expect(NameValueEditorForm.tabFromForm(draft) == .fillParts)
        draft.fillEmptyPartsFromForm()
        #expect(draft.parts.map(\.value) == ["John", "Smith"])

        // Once there are parts, Tab goes to them, even after Form changes.
        draft.form = "John Henry Smith"
        #expect(NameValueEditorForm.tabFromForm(draft) == .firstPart)
    }

    @Test func tabOnASavedNameGoesToItsParts() {
        let draft = NameValueDraft(
            form: "John Smith",
            parts: [
                CatalogNameValuePart(value: "Jon", type: "given"),
                CatalogNameValuePart(value: "Smith", type: "surname"),
            ]
        )
        #expect(NameValueEditorForm.tabFromForm(draft) == .firstPart)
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
