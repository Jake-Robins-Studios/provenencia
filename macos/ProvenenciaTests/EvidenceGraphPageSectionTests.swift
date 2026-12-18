import Testing
@testable import Provenencia

/// The page's sections and the step between them: the cards, the add-card toolbar, the Citations.
struct EvidenceGraphPageSectionTests {
    @Test func stepsWrapBothWays() {
        typealias Section = EvidenceGraphPageSection
        #expect(Section.stepped(from: .cards, .next, hasCitations: true) == .palette)
        #expect(Section.stepped(from: .palette, .next, hasCitations: true) == .citations)
        #expect(Section.stepped(from: .citations, .next, hasCitations: true) == .cards)
        #expect(Section.stepped(from: .cards, .previous, hasCitations: true) == .citations)
        #expect(Section.stepped(from: .citations, .previous, hasCitations: true) == .palette)
        #expect(Section.stepped(from: .palette, .previous, hasCitations: true) == .cards)
    }

    @Test func passesOverCitationsWithNone() {
        typealias Section = EvidenceGraphPageSection
        #expect(Section.stepped(from: .cards, .next, hasCitations: false) == .palette)
        #expect(Section.stepped(from: .palette, .next, hasCitations: false) == .cards)
        #expect(Section.stepped(from: .cards, .previous, hasCitations: false) == .palette)
        #expect(Section.stepped(from: .palette, .previous, hasCitations: false) == .cards)
    }
}
