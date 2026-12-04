import Foundation
import Testing
@testable import Provenencia

@Suite
struct ConclusionSummaryDisplayTests {
    private let entity = CatalogCanonicalEntity(id: "e1", ref: "PER-7KD45", subjectTypeID: "t", label: "Mother of James")
    private let en = Locale(identifier: "en_US")

    private func person(_ source: CatalogTitleSource, name: String? = "John Smith") -> CatalogConclusionSummary {
        .person(CatalogPersonSummary(
            entity: entity,
            name: name.map { CatalogNameValue(form: $0) },
            nameValueCount: name == nil ? 0 : 1,
            titleSource: source
        ))
    }

    private func event(_ source: CatalogTitleSource) -> CatalogConclusionSummary {
        .event(CatalogEventSummary(
            entity: entity,
            title: CatalogEventTitle(rule: .recordedName, recordedName: "The Great Fire"),
            titleSource: source
        ))
    }

    private func place(_ source: CatalogTitleSource) -> CatalogConclusionSummary {
        .place(CatalogPlaceSummary(entity: entity, names: ["Leeds"], titleSource: source))
    }

    private func organization(_ source: CatalogTitleSource, type: String? = "household") -> CatalogConclusionSummary {
        .organization(CatalogOrganizationSummary(
            entity: entity,
            names: ["Smith"],
            type: CatalogTermFacts(
                term: type.map { .term(id: "t", key: $0, label: "Household", origin: CatalogOrigin.provenencia) },
                count: type == nil ? 0 : 1
            ),
            titleSource: source
        ))
    }

    /// AC-2.4: an organization is titled by its first name, its label or its ref, as every kind is.
    @Test func organizationTitlesByNameLabelOrRef() {
        #expect(ConclusionSummaryDisplay.titleSource(organization(.name)) == .name("Smith"))
        #expect(ConclusionSummaryDisplay.titleSource(organization(.label)) == .label("Mother of James"))
        #expect(ConclusionSummaryDisplay.titleSource(organization(.ref)) == .ref("PER-7KD45"))
        #expect(ConclusionSummaryDisplay.namedTitle(organization(.name)) == .name("Smith"))
        #expect(ConclusionSummaryDisplay.namedTitle(organization(.ref)) == nil)
        #expect(ConclusionSummaryDisplay.ref(organization(.name)) == "PER-7KD45")
        #expect(ConclusionSummaryDisplay.secondary(organization(.name)) == "Household")
        #expect(ConclusionSummaryDisplay.secondary(organization(.name, type: nil)) == "")
    }

    @Test func eachSourceDrawsNameLabelOrRefForEveryKind() {
        let kinds: [(name: String, make: (CatalogTitleSource) -> CatalogConclusionSummary)] = [
            ("John Smith", { self.person($0) }),
            ("The Great Fire", { self.event($0) }),
            ("Leeds", { self.place($0) }),
            ("Smith", { self.organization($0) }),
        ]
        for kind in kinds {
            #expect(ConclusionSummaryDisplay.titleSource(kind.make(.name), locale: en) == .name(kind.name))
            #expect(ConclusionSummaryDisplay.titleSource(kind.make(.label), locale: en) == .label("Mother of James"))
            #expect(ConclusionSummaryDisplay.titleSource(kind.make(.ref), locale: en) == .ref("PER-7KD45"))
        }
    }

    @Test func aNameSourceWithNoNameDrawsTheRef() {
        #expect(ConclusionSummaryDisplay.titleSource(person(.name, name: nil)) == .ref("PER-7KD45"))
        #expect(ConclusionSummaryDisplay.titleSource(.name, entity: entity, name: nil) == .ref("PER-7KD45"))
        #expect(ConclusionSummaryDisplay.titleSource(.name, entity: entity, name: .name("")) == .ref("PER-7KD45"))
    }

    @Test func aLabelOrRefIsDrawnAsSentUntrimmed() {
        var padded = entity
        padded.label = " Mother "
        #expect(ConclusionSummaryDisplay.titleSource(.label, entity: padded, name: nil) == .label(" Mother "))
    }

    @Test func titleIsTheSourcesText() {
        #expect(ConclusionSummaryDisplay.title(person(.name)) == "John Smith")
        #expect(ConclusionSummaryDisplay.title(person(.label)) == "Mother of James")
    }

    @Test func unsummarizedIsLabelThenRef() {
        var blank = entity
        blank.label = " "
        #expect(ConclusionSummaryDisplay.unsummarized(blank) == .ref("PER-7KD45"))
        var labelled = entity
        labelled.label = "Grandpa's fire"
        #expect(ConclusionSummaryDisplay.unsummarized(labelled) == .label("Grandpa's fire"))
    }
}
