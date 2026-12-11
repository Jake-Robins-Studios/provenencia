import Testing
@testable import Provenencia

@Suite
struct EvidenceGraphSheetTests {
    private func form(_ label: String = "") -> EvidenceGraphCardForm {
        EvidenceGraphCardForm(draft: EvidenceGraphModel.CreateDraft(label: label, description: ""))
    }

    private func copy(_ sheet: EvidenceGraphSheet) -> PVFormDialogCopy {
        sheet.copy(labels: { _, _ in ("", "") })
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
            #expect(EvidenceGraphSheet.create(.person, at: cell, form: form(label)).canConfirm(row: EvidenceGraphSheet.RowState()) == open)
            #expect(
                EvidenceGraphSheet.edit(subjectID: "p1", kind: .primary(.person), form: form(label)).canConfirm(row: EvidenceGraphSheet.RowState()) == open
            )
        }
        #expect(EvidenceGraphSheet.edit(subjectID: "b1", kind: .bridge(.relationship), form: form("")).canConfirm(row: EvidenceGraphSheet.RowState()))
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

    @Test func rowValueReadsTheRowAndItsLabels() {
        let value = EvidenceCardValueSheet(
            target: .add(subjectID: "p1"), propertyID: "prop-birth", kind: .date
        )
        let sheet = EvidenceGraphSheet.rowValue(value)
        let copy = sheet.copy(labels: { property, subject in
            #expect(property == "prop-birth" && subject == "p1")
            return ("Birth date", "John Hale")
        })
        #expect(copy.verbatimTitle == "Birth date")
        #expect(copy.verbatimSubtitle == "John Hale")
        #expect(L10n.string(copy.confirm) == L10n.string(L10n.EvidenceGraph.editConfirm))
        #expect(sheet.identifierPrefix == "evidenceGraph.rowValue")
        #expect(sheet.width(widthClass: .regular) == 520 && sheet.width(widthClass: .wide) == 520)
        let picture = EvidenceGraphSheet.rowValue(EvidenceCardValueSheet(
            target: .add(subjectID: "p1"), propertyID: "prop-likeness", kind: .depiction
        ))
        #expect(picture.copy(labels: { _, _ in ("Likeness", "John Hale") }).verbatimSubtitle == "John Hale")
        #expect(picture.copy(labels: { _, _ in ("Likeness", "John Hale") }).verbatimTitle == "Likeness")
        #expect(L10n.string(picture.copy(labels: { _, _ in ("Likeness", "John Hale") }).confirm)
            == L10n.string(L10n.EvidenceGraph.editConfirm))
        #expect(picture.width(widthClass: .regular) == 720 && picture.width(widthClass: .wide) == 1120)
        #expect(sheet.rowValue == value)
        #expect(sheet.form == nil && sheet.badgeKind == nil)

        // The row's state, and nothing of the sheet's own, answers.
        let idle = EvidenceGraphSheet.RowState()
        let ready = EvidenceGraphSheet.RowState(isDirty: true, canConfirm: true, isRunning: true)
        #expect(!sheet.canConfirm(row: idle) && sheet.canConfirm(row: ready))
        #expect(!sheet.isDirty(row: idle) && sheet.isDirty(row: ready))
        #expect(!sheet.isRunning(modelSaving: true, row: idle) && sheet.isRunning(modelSaving: false, row: ready))

        // The other cases ignore it.
        let create = EvidenceGraphSheet.create(.person, at: CatalogGridCell(gridX: 0, gridY: 0), form: form("Person"))
        #expect(create.canConfirm(row: idle) && !create.isDirty(row: ready))
        #expect(create.isRunning(modelSaving: true, row: idle) && !create.isRunning(modelSaving: false, row: ready))
        #expect(create.width(widthClass: .regular) == 480)
    }
}
