import Testing
@testable import Provenencia

/// The rules of a term being added, shared by the composer's dialog and the card's sheet.
@Suite
struct ObservationNewTermDraftTests {
    @Test func confirmRules() {
        var blank = ObservationNewTermDraft(propertyID: "prop-role", label: "  ")
        #expect(!blank.canConfirm && !blank.isDirty)
        #expect(blank.beginConfirm() == nil)
        #expect(!blank.isSaving)

        var draft = ObservationNewTermDraft(propertyID: "prop-role", label: " Cooper ")
        #expect(draft.canConfirm && draft.isDirty)
        #expect(draft.beginConfirm() == "Cooper")
        #expect(draft.isSaving && !draft.canConfirm && draft.error == nil)
        // A second confirm while one runs does nothing.
        #expect(draft.beginConfirm() == nil)

        draft.fail("That term exists.")
        #expect(draft.error == "That term exists.")
        #expect(draft.label == " Cooper ")
        #expect(!draft.isSaving && draft.canConfirm)
    }
}
