import Foundation
import Testing
@testable import Provenencia

struct OrganizationDetailTests {
    private typealias D = ReconciledValueDisplayTests
    private let en = Locale(identifier: "en_US")

    private func term(_ key: String, _ label: String) -> CatalogConclusionValue {
        .term(id: "t-\(key)", key: key, label: label, origin: CatalogOrigin.provenencia)
    }

    private func detail(
        label: String = "",
        ref: String = "ORG-4HK2P",
        fields: [CatalogConclusionField] = [],
        summary: CatalogOrganizationSummary? = nil
    ) -> CatalogConclusionDetail {
        CatalogConclusionDetail(
            entity: CatalogCanonicalEntity(id: "e1", ref: ref, subjectTypeID: "t", label: label),
            fields: fields,
            memberCount: 2,
            summary: summary.map { .organization($0) }
        )
    }

    private func content(_ detail: CatalogConclusionDetail) -> OrganizationDetailContent {
        OrganizationDetailContent(detail: detail, locale: en)
    }

    private func namesField(_ names: [String]) -> CatalogConclusionField {
        D.field(
            "multiple", key: "organization_name", label: "Organization name", valueType: "text",
            names.enumerated().map { D.value($0.offset + 1, "kept", .text($0.element)) },
            outcomes: names.enumerated().map {
                D.outcome("n\($0.offset)", "kept", rank: $0.offset + 1, source: "s\($0.offset)", recorded: .text($0.element))
            },
            counts: .init(records: names.count, sources: names.count)
        )
    }

    private func typeField(_ types: [(String, String)], counts: CatalogFieldRecordCounts) -> CatalogConclusionField {
        D.field(
            types.count > 1 ? "mixed" : "single",
            key: "organization_type", label: "Organization type", valueType: "term",
            types.enumerated().map { D.value($0.offset + 1, "kept", term($0.element.0, $0.element.1)) },
            outcomes: types.enumerated().map {
                D.outcome("t\($0.offset)", "kept", rank: $0.offset + 1, source: "ts\($0.offset)", recorded: term($0.element.0, $0.element.1))
            },
            counts: counts
        )
    }

    private func summary(
        names: [String] = [],
        type: CatalogConclusionValue? = nil,
        titleSource: CatalogTitleSource = .name,
        label: String = ""
    ) -> CatalogOrganizationSummary {
        CatalogOrganizationSummary(
            entity: CatalogCanonicalEntity(id: "e1", ref: "ORG-4HK2P", subjectTypeID: "t", label: label),
            names: names,
            type: CatalogTermFacts(term: type, count: type == nil ? 0 : 1),
            titleSource: titleSource
        )
    }

    /// AC-1.1: the household is titled by its first name, typed under it, and its two rows list
    /// the kept names and the type.
    @Test func aNamedHouseholdShowsItsNamesAndType() {
        let page = content(detail(
            fields: [namesField(["Smith", "Smith family"]), typeField([("household", "Household")], counts: .init(records: 1, sources: 1))],
            summary: summary(names: ["Smith", "Smith family"], type: term("household", "Household"))
        ))
        #expect(page.title == .name("Smith"))
        #expect(page.type == "Household")
        #expect(page.typeIsRecorded)
        #expect(page.members == "2 records")
        #expect(page.rows.map(\.label) == ["Names", "Type"])
        #expect(page.rows[0].shown.listedValues.map(\.text) == ["Smith", "Smith family"])
        #expect(page.rows[1].shown.lead == "Household")
        #expect(page.rows.allSatisfy { $0.hasRecords })
    }

    /// AC-1.2: an organization with only a research label is titled by it, and its Names are stated empty.
    @Test func aLabelOnlyOrganizationIsTitledByItsLabel() {
        let page = content(detail(
            label: "the Smith household",
            summary: summary(titleSource: .label, label: "the Smith household")
        ))
        #expect(page.title == .label("the Smith household"))
        #expect(page.rows[0].shown.lead == nil)
        #expect(page.rows[0].shown.emptyText == "No names recorded")
    }

    /// AC-1.3: with no name, no label and no type, the ref titles it and the line says so, muted.
    @Test func anUnrecordedOrganizationIsTitledByItsRef() {
        for page in [
            content(detail(summary: summary(titleSource: .ref))),
            content(detail()),
        ] {
            #expect(page.title == .ref("ORG-4HK2P"))
            #expect(page.type == "No type recorded")
            #expect(!page.typeIsRecorded)
            #expect(page.rows.map(\.shown.lead) == [nil, nil])
            #expect(page.rows.map(\.shown.emptyText) == ["No names recorded", "No type recorded"])
            #expect(page.rows.allSatisfy { !$0.hasRecords })
        }
    }

    /// AC-1.4: two records that give different types read mixed; the line shows the first, and
    /// the Type row's sheet lists both records.
    @Test func twoTypesReadMixedAndTheLineShowsTheFirst() {
        let field = typeField([("military", "Military"), ("government", "Government")], counts: .init(records: 2, sources: 2))
        let page = content(detail(
            fields: [field],
            summary: summary(names: ["Regiment"], type: term("military", "Military"))
        ))
        #expect(page.type == "Military")
        #expect(page.rows[1].shown.badge == .mixed)
        #expect(page.rows[1].provenanceContent(records: D.readOf(field)).records.count == 2)
    }

    /// D-6: an organization has no gallery and its header thumb is the kind's mark.
    @Test func thereIsNoGalleryAndTheThumbIsTheMark() {
        let page = content(detail())
        #expect(page.gallery.tiles.isEmpty)
        #expect(page.gallery.choose == nil)
        #expect(page.gallery.fallbackMark == .subjectOrganization)
        #expect(page.thumbnail.mark == .subjectOrganization)
        #expect(page.thumbnail.label == L10n.Conclusions.organizationMark)
        #expect(page.thumbnail.imageRelPath == "")
    }
}
