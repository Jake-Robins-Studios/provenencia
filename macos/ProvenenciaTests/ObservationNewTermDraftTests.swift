import SwiftUI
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

    /// Both sheets host the field over a binding that reads the draft captured when the view drew.
    /// Each keystroke must land through it, starting from an empty draft with an error showing.
    @MainActor
    @Test func typingLandsThroughAHostThatReadsACapturedDraft() {
        final class Host { var sheet = ObservationNewTermDraft(propertyID: "prop-role", error: "That term exists.") }
        let host = Host()
        let captured = host.sheet
        let text = ObservationNewTermField.typing(
            into: Binding(get: { captured }, set: { host.sheet = $0 })
        )
        text.wrappedValue = "Radar Officer"
        #expect(host.sheet.label == "Radar Officer")
        #expect(host.sheet.error == nil)
        #expect(host.sheet.canConfirm)
    }
}
