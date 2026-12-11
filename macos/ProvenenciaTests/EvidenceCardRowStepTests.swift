import Testing
@testable import Provenencia

/// What a key does in each step of a card's open row.
@Suite
struct EvidenceCardRowStepTests {
    @Test func moves() {
        // The property step: Escape closes; Return goes on only with a kept Property.
        #expect(EvidenceCardRowStep.property.move(for: .cancel, hasProperty: false, hasValue: false) == .close)
        #expect(EvidenceCardRowStep.property.move(for: .cancel, hasProperty: true, hasValue: true) == .close)
        #expect(EvidenceCardRowStep.property.move(for: .submit, hasProperty: true, hasValue: false) == .forward)
        #expect(EvidenceCardRowStep.property.move(for: .submit, hasProperty: false, hasValue: true) == .none)
        // The value step: Escape goes back; Return saves only with a value.
        #expect(EvidenceCardRowStep.value.move(for: .cancel, hasProperty: true, hasValue: false) == .back)
        #expect(EvidenceCardRowStep.value.move(for: .cancel, hasProperty: true, hasValue: true) == .back)
        #expect(EvidenceCardRowStep.value.move(for: .submit, hasProperty: true, hasValue: true) == .save)
        #expect(EvidenceCardRowStep.value.move(for: .submit, hasProperty: true, hasValue: false) == .none)
        // Editing a saved row has no property step to go back to: Escape closes it.
        #expect(EvidenceCardRowStep.value.move(for: .cancel, hasProperty: true, hasValue: true, isEditing: true) == .close)
        #expect(EvidenceCardRowStep.value.move(for: .submit, hasProperty: true, hasValue: true, isEditing: true) == .save)
    }
}
