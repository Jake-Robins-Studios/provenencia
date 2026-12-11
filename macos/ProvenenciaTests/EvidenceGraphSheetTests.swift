import Testing
@testable import Provenencia

@Suite
struct EvidenceGraphSheetTests {
    private func form(_ label: String = "") -> EvidenceGraphCardForm {
        EvidenceGraphCardForm(draft: EvidenceGraphModel.CreateDraft(label: label, description: ""))
    }

    private func copy(_ sheet: EvidenceGraphSheet) -> PVFormDialogCopy {
        sheet.copy(propertyLabel: { _ in "" })
    }

    @Test func copyFollowsTheCase() {
        let cell = CatalogGridCell(gridX: 1, gridY: 2)
        let create = EvidenceGraphSheet.create(.event, at: cell, form: form())
        #expect(L10n.string(copy(create).title) == L10n.string(EvidencePrimaryKind.event.descriptor.copy.graphAddTitle))
        #expect(L10n.string(copy(create).confirm) == L10n.string(L10n.EvidenceGraph.createConfirm))
        #expect(create.identifierPrefix == "evidenceGraph.create")
        #expect(create.badgeKind == .event)
        #expect(create.fields == [.label, .description])

        let person = EvidenceGraphSheet.edit(subjectID: "p1", kind: .primary(.person), form: form())
        #expect(L10n.string(copy(person).title) == L10n.string(EvidencePrimaryKind.person.descriptor.copy.graphEditTitle))
        #expect(L10n.string(copy(person).confirm) == L10n.string(L10n.EvidenceGraph.editConfirm))
        #expect(person.identifierPrefix == "evidenceGraph.edit")
        #expect(person.editingSubjectID == "p1")
        #expect(person.badgeKind == .person)

        for kind in EvidenceBridgeKind.allCases {
            let bridge = EvidenceGraphSheet.edit(subjectID: "b1", kind: .bridge(kind), form: form())
            #expect(L10n.string(copy(bridge).title) == L10n.string(kind.descriptor.copy.editTitle))
            #expect(bridge.isBridge)
            #expect(bridge.badgeKind == nil)
            #expect(bridge.fields == [.description])
        }
    }

    @Test func aFormIsDirtyOnlyWhenItsDraftLeavesTheBaseline() {
        var sheet = EvidenceGraphSheet.create(.person, at: CatalogGridCell(gridX: 0, gridY: 0), form: form("Person"))
        #expect(sheet.form?.isDirty == false)
        sheet.form?.draft.label = "Alice"
        #expect(sheet.form?.isDirty == true)
        sheet.form?.draft.label = "Person"
        #expect(sheet.form?.isDirty == false)
    }

    @Test func confirmIsOpenUnlessAPrimaryLabelIsBlank() {
        let cell = CatalogGridCell(gridX: 0, gridY: 0)
        for (label, open) in [("", false), ("   ", false), ("Alice", true)] {
            #expect(EvidenceGraphSheet.create(.person, at: cell, form: form(label)).canConfirm == open)
            #expect(
                EvidenceGraphSheet.edit(subjectID: "p1", kind: .primary(.person), form: form(label)).canConfirm == open
            )
        }
        #expect(EvidenceGraphSheet.edit(subjectID: "b1", kind: .bridge(.relationship), form: form("")).canConfirm)
    }

    @Test func noSheetCopyIsTheCreateDialogs() {
        #expect(
            L10n.string(EvidenceGraphSheet.noSheetTitle)
                == L10n.string(EvidencePrimaryKind.person.descriptor.copy.graphAddTitle)
        )
        #expect(L10n.string(EvidenceGraphSheet.noSheetConfirmLabel) == L10n.string(L10n.EvidenceGraph.createConfirm))
        let create = EvidenceGraphSheet.create(.person, at: CatalogGridCell(gridX: 0, gridY: 0), form: form())
        #expect(EvidenceGraphSheet.noSheetIdentifierPrefix == create.identifierPrefix)
        #expect(EvidenceGraphSheet.primaryFields == create.fields)
    }
}
