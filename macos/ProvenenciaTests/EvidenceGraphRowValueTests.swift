import Foundation
import Testing
@testable import Provenencia

/// The graph model's side of the value sheet: it presents the open row's name or date, saves it
/// through the row, and cancels it back to the row's property step.
@Suite(.serialized)
@MainActor
struct EvidenceGraphRowValueTests {
    private let projectDir = "/tmp/evidence-graph-row-value.provenencia"
    private let graphID = "g-1"
    private let personID = "sub-person-1"

    /// A Birth date abt. 1838 and a Name with parts on `cit-1`, and a Likeness, on the Person.
    private var saved: [CatalogObservation] {
        entrySavedValueObservations(
            subjectID: personID,
            nameParts: [
                CatalogNameValuePart(value: "John", type: "given"),
                CatalogNameValuePart(value: "Hale", type: "surname"),
            ]
        )
    }

    private func graphModel() async throws -> (EvidenceGraphModel, FakeStore) {
        try await entryGraphModel(projectDir: projectDir, graphID: graphID, observations: saved)
    }

    private func year(_ year: Int32) -> DateValueDraft {
        var date = DateValueDraft.empty()
        date.startYear = year
        return date
    }

    @Test func aSheetRowSavesAndOpensAFreshRow() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryBirthDate.id)
        #expect(model.sheet == .rowValue(EvidenceCardValueSheet(
            target: .add(subjectID: personID), propertyID: entryBirthDate.id, kind: .date
        )))
        #expect(!model.rowSheetState.canConfirm)
        entry.setDate(year(1840))
        #expect(model.rowSheetState.canConfirm && model.rowSheetState.isDirty)

        #expect(await model.confirmRowValue())
        #expect(writes(store) == ["addObservationsToCitation citationID=cit-1 observations=1"])
        #expect(store.observationsByGraph[graphID]?.last?.date?.startYear == 1840)
        #expect(model.sheet == nil)
        // A fresh row on the same Subject, in its property step.
        #expect(entry.liveSubjectID == personID)
        #expect(entry.step == .property)
        #expect(entry.draft.value?.values.propertyID == "")
    }

    @Test func aFailedSheetSaveKeepsTheSheet() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryBirthDate.id)
        entry.setDate(year(1840))
        store.addObservationsToCitationError = WriteFailed()

        #expect(await model.confirmRowValue() == false)
        guard case .rowValue = model.sheet else {
            Issue.record("the sheet closed")
            return
        }
        #expect(entry.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(entry.draft.value?.values.valueFields.dateDraft.startYear == 1840)
        // The sheet shows the error; the card's row shows none.
        #expect(entry.liveOpenRow?.row.inSheet == true)
        #expect(!model.rowSheetState.isRunning)
        #expect(model.rowSheetState.canConfirm)
    }

    @Test func aNameSavesItsFormAndANegativeDate() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryName.id)
        var name = NameValueDraft.empty()
        name.form = "John Henry Hale"
        entry.setName(name)
        #expect(await model.confirmRowValue())
        #expect(store.observationsByGraph[graphID]?.last?.nameForm == "John Henry Hale")

        // The fresh row on the same Subject saves a negative date.
        entry.choose(propertyID: entryBirthDate.id)
        entry.setDate(year(1840))
        entry.setNegative(true)
        #expect(await model.confirmRowValue())
        #expect(store.observationsByGraph[graphID]?.last?.polarity == ObservationPolarity.negative.rawValue)
        #expect(writes(store).count == 2)
    }

    @Test func cancellingASheetRow() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryBirthDate.id)
        model.cancelSheet()
        #expect(model.sheet == nil)
        #expect(entry.liveSubjectID == personID)
        #expect(entry.step == .property)
        #expect(entry.draft.value?.values.propertyID == entryBirthDate.id)
        #expect(writes(store).isEmpty)

        // An edit closes the row.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")
        )
        #expect(entry.editingObservationID == "obs-birth")
        model.cancelSheet()
        #expect(model.sheet == nil)
        #expect(entry.liveSubjectID == nil)
        #expect(writes(store).isEmpty && updates(store).isEmpty)
    }

    @Test func doubleClickOnANameDateOrPictureRowOpensTheSheet() async throws {
        let (model, _) = try await graphModel()
        let location = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")
        )
        #expect(location == nil)
        #expect(model.sheet == .rowValue(EvidenceCardValueSheet(
            target: .edit(observationID: "obs-birth", subjectID: personID),
            propertyID: entryBirthDate.id, kind: .date
        )))
        #expect(model.sheetLabels(propertyID: entryBirthDate.id, subjectID: personID).property == "Birth date")
        #expect(model.sheetLabels(propertyID: entryBirthDate.id, subjectID: personID).subject == "Margt.")

        // A picture opens its own sheet; the composer stays closed.
        model.cancelSheet()
        let likeness = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-likeness")
        )
        #expect(likeness == nil)
        #expect(model.sheet == .rowValue(EvidenceCardValueSheet(
            target: .edit(observationID: "obs-likeness", subjectID: personID),
            propertyID: entryLikeness.id, kind: .depiction
        )))
        #expect(model.pictureSheet != nil)
        model.cancelSheet()
        #expect(model.pictureSheet == nil)
    }

    @Test func anEditSavesOnItsOwnCitation() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")
        )
        entry.setDate(year(1839))
        #expect(model.rowSheetState.isDirty)
        #expect(await model.confirmRowValue())
        #expect(updates(store).count == 1)
        #expect(updates(store).first?.observation.citationID == "cit-1")
        #expect(updates(store).first?.observation.date?.startYear == 1839)
        #expect(model.sheet == nil)
        // A saved edit closes with no fresh row.
        #expect(entry.liveSubjectID == nil)
    }

    @Test func anUnchangedNameEditWritesNothing() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-name")
        )
        #expect(model.sheet?.rowValue?.kind == .name)
        #expect(!model.rowSheetState.isDirty)
        #expect(await model.confirmRowValue())
        #expect(updates(store).isEmpty)
        #expect(entry.liveSubjectID == nil)

        // Reopened, a changed Form is typed work, and so is Negative alone.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-name")
        )
        var name = try #require(entry.draft.value?.values.valueFields.nameDraft)
        name.form = "John Henry Hale"
        entry.setName(name)
        #expect(model.rowSheetState.isDirty)
        let savedName = try #require(model.currentSnapshot()?.savedRow("obs-name", onCard: personID))
        entry.setName(NameValueDraft(from: savedName))
        #expect(!model.rowSheetState.isDirty)
        entry.setNegative(true)
        #expect(model.rowSheetState.isDirty)
    }
}
