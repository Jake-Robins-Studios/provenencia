import Foundation
import os
import Testing
@testable import Provenencia

/// The open row's controller: steps, saves on the selected Citation, refusals, what counts as typed
/// work, and what closes the row.
@Suite(.serialized)
@MainActor
struct EvidenceCardEntryControllerTests {
    private let projectDir = "/tmp/evidence-card-entry.provenencia"
    private let graphID = "g-1"
    private let personID = "sub-person-1"

    private struct WriteFailed: Error {}

    private func harness() async -> EvidenceCardEntryHarness {
        await EvidenceCardEntryHarness(projectDir: projectDir, graphID: graphID, personID: personID)
    }

    private func writes(_ harness: EvidenceCardEntryHarness) -> [String] {
        harness.store.recordedCalls.filter { $0.hasPrefix("addObservationsToCitation") }
    }

    private func written(_ harness: EvidenceCardEntryHarness) -> CatalogObservation? {
        harness.store.observationsByGraph[graphID]?.last
    }

    // MARK: T-9

    @Test func savesOnTheSelectedCitationAndOpensAFreshRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        #expect(controller.liveSubjectID == personID)
        #expect(controller.step == .property)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.step == .value)
        controller.setText("Farmer", number: false)
        // The selection changed after the row was typed: the write follows the control at call time.
        harness.citationID = "cit-2"
        await controller.submit()
        #expect(writes(harness) == ["addObservationsToCitation citationID=cit-2 observations=1"])
        #expect(written(harness)?.valueText == "Farmer")
        #expect(written(harness)?.propertyID == entryOccupation.id)
        // A fresh row on the same Subject, property step.
        #expect(controller.liveSubjectID == personID)
        #expect(controller.step == .property)
        #expect(controller.draft.value?.propertyID == "")
        #expect(controller.draft.error == nil)
    }

    /// A save is spoken at its start and again with the row it wrote, as the card speaks that row.
    @Test func aSaveSpeaksItsStartAndTheSavedRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        await controller.submit()
        #expect(harness.announced == [L10n.string(L10n.EvidenceGraph.rowSaving), "Occupation, Farmer"])
    }

    @Test func negativeIsSavedAndResets() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        #expect(!controller.offersNegative)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.offersNegative)
        #expect(!controller.isNegative)
        controller.setText("Miner", number: false)
        controller.setNegative(true)
        #expect(controller.isNegative)
        #expect(controller.liveOpenRow?.row.offersNegative == true)
        await controller.submit()
        #expect(written(harness)?.valueText == "Miner")
        #expect(written(harness)?.polarity == ObservationPolarity.negative.rawValue)
        #expect(writes(harness).count == 1)
        // The fresh row starts positive, and its next value step too.
        #expect(!controller.isNegative)
        controller.choose(propertyID: entryOccupation.id)
        #expect(!controller.isNegative)

        // A yes or no offers none, and a flip is ignored.
        controller.choose(propertyID: entryCanRead.id)
        #expect(!controller.offersNegative)
        #expect(controller.liveOpenRow?.row.offersNegative == false)
        controller.setNegative(true)
        #expect(!controller.isNegative)

        // Negative checked, Escape, the same Property: still negative. Another Property: positive.
        controller.choose(propertyID: entryOccupation.id)
        controller.setNegative(true)
        controller.back()
        #expect(controller.isNegative)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.isNegative)
        controller.back()
        controller.choose(propertyID: entryAge.id)
        #expect(!controller.isNegative)

        // Negative alone is not typed work.
        controller.choose(propertyID: entryOccupation.id)
        controller.setNegative(true)
        #expect(!controller.draft.isDirty)
        await controller.handle(.submit)
        #expect(writes(harness).count == 1)

        // A failed save keeps Negative checked.
        controller.setText("Miner", number: false)
        harness.store.addObservationsToCitationError = WriteFailed()
        await controller.submit()
        #expect(controller.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(controller.isNegative)
    }

    // MARK: T-10

    @Test func valueKindsAreWrittenAsTheirType() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryAge.id)
        controller.setText("42", number: true)
        await controller.submit()
        #expect(written(harness)?.valueInteger == 42)

        controller.choose(propertyID: entryOccupation.id)
        controller.setText("  Hale farm ", number: false)
        await controller.submit()
        #expect(written(harness)?.valueText == "Hale farm")

        controller.choose(propertyID: entryCanRead.id)
        controller.chooseBoolean(true)
        await controller.submit()
        #expect(written(harness)?.valueBoolean == true)
        controller.choose(propertyID: entryCanRead.id)
        controller.chooseBoolean(false)
        await controller.submit()
        #expect(written(harness)?.valueBoolean == false)
        #expect(writes(harness).count == 4)
    }

    // MARK: T-11

    @Test func refusalsKeepTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryAge.id)
        controller.setText("forty", number: true)
        await controller.submit()
        let refusal = ObservationEntryRefusal.value(.invalidInteger).message
        #expect(writes(harness).isEmpty)
        #expect(controller.draft.error == refusal)
        #expect(controller.draft.value?.valueFields.valueIntegerText == "forty")
        #expect(harness.announced == [refusal])
        #expect(controller.step == .value)

        controller.setText("42", number: true)
        #expect(controller.draft.error == nil)
        harness.store.addObservationsToCitationError = WriteFailed()
        await controller.submit()
        #expect(controller.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(controller.draft.value?.valueFields.valueIntegerText == "42")
        harness.store.addObservationsToCitationError = nil
        await controller.submit()
        #expect(written(harness)?.valueInteger == 42)

        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        harness.citationID = nil
        let before = writes(harness).count
        await controller.submit()
        #expect(writes(harness).count == before)
        #expect(controller.draft.error == L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation))
    }

    // MARK: T-12

    @Test func propertyAloneIsNotDirty() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.draft.isOpen && !controller.draft.isDirty)
        controller.setText("Farm", number: false)
        #expect(controller.draft.isDirty)
        controller.setText("   ", number: false)
        #expect(!controller.draft.isDirty)
        // Return on an empty text value writes nothing.
        await controller.handle(.submit)
        #expect(writes(harness).isEmpty)
        #expect(controller.step == .value)
        // A yes or no is typed work only once picked.
        controller.choose(propertyID: entryCanRead.id)
        #expect(!controller.draft.isDirty)
        // A term is typed work only once picked: a query the researcher typed and did not pick is not.
        controller.choose(propertyID: entryRole.id)
        #expect(controller.step == .value)
        #expect(!controller.draft.isDirty)
    }

    // MARK: T-13

    @Test func goneSubjectOrPropertyClosesTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.liveSubjectID == personID)
        // The Property left the vocabulary: the row reads closed.
        harness.session.setQueryValue(
            CatalogQueryKey.propertiesWorkspace(project: harness.session.projectKey), value: PropertiesSnapshot.empty
        )
        #expect(controller.liveSubjectID == nil)
        #expect(controller.openRows(for: [personID])[personID] == nil)

        // The Subject left the graph.
        let other = await self.harness()
        other.controller.open(subjectID: personID)
        other.controller.choose(propertyID: entryOccupation.id)
        #expect(other.controller.liveSubjectID == personID)
        other.snapshot = EvidenceGraphSnapshot(graphId: graphID)
        #expect(other.controller.liveSubjectID == nil)
        #expect(other.controller.openRows(for: [personID])[personID] == nil)
    }

    // MARK: T-14

    @Test func selectionClosesTheRowUnlessItIsTheOpenSubjectAlone() async throws {
        let harness = await harness()
        let controller = harness.controller
        var selection = GraphCanvasSelection()

        controller.open(subjectID: personID)
        selection.select(personID)
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == personID)

        selection.select("other")
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == nil)

        controller.open(subjectID: personID)
        selection.select(nil)
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == nil)

        controller.open(subjectID: personID)
        selection.replace([personID, "other"], within: [personID, "other"])
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == nil)
    }

    /// A close that comes mid-save lets the one write finish, then ends the row with no fresh one.
    @Test func closingMidSaveWritesOnceAndLeavesNoFreshRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        let hold = harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        var selection = GraphCanvasSelection()
        selection.select("other")
        controller.selectionChanged(to: selection)
        hold.release()
        await saving.value
        #expect(writes(harness).count == 1)
        #expect(controller.liveSubjectID == nil)
        #expect(!controller.draft.isOpen)
        #expect(controller.liveView == nil)
    }

    /// Add property on another card mid-save: the save finishes on the first row, which closes, and
    /// the other card's row opens with none of the save's error.
    @Test func addPropertyOnAnotherCardMidSaveOpensItAfterTheSave() async throws {
        let harness = await harness()
        harness.addPerson(id: "sub-person-2", label: "Mary Hale")
        let controller = harness.controller
        let hold = harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        harness.store.addObservationsToCitationError = WriteFailed()
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        controller.open(subjectID: "sub-person-2")
        // Nothing moved yet: the row is still the one saving.
        #expect(controller.liveSubjectID == personID)
        hold.release()
        await saving.value
        #expect(controller.liveSubjectID == "sub-person-2")
        #expect(controller.step == .property)
        #expect(controller.draft.error == nil)
        #expect(!controller.draft.isSaving)
        // The failed save's error was spoken, since its row is gone.
        #expect(harness.announced.contains(L10n.Errors.message(for: WriteFailed())))
    }

    /// A save that fails after its row was closed mid-flight is spoken.
    @Test func aFailedSaveOnAClosedRowIsSpoken() async throws {
        let harness = await harness()
        let controller = harness.controller
        let hold = harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        harness.store.addObservationsToCitationError = WriteFailed()
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        controller.close()
        hold.release()
        await saving.value
        #expect(controller.liveSubjectID == nil)
        #expect(harness.announced.last == L10n.Errors.message(for: WriteFailed()))
    }

    // MARK: Steps

    @Test func escapeInTheValueStepGoesBackKeepingTheProperty() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Hale", number: false)
        await controller.handle(.cancel)
        #expect(controller.step == .property)
        #expect(controller.hasProperty)
        #expect(controller.propertyLabel == "Occupation")
        // Return goes forward again, with the value empty.
        await controller.handle(.submit)
        #expect(controller.step == .value)
        #expect(controller.draft.value?.valueFields.valueText == "")
        // Escape in the property step closes the row.
        await controller.handle(.cancel)
        await controller.handle(.cancel)
        #expect(controller.liveSubjectID == nil)
    }

    /// A picked term or yes or no is the draft's value until Return; it does not save.
    @Test func aPickedTermWaitsForReturn() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryRole.id)
        controller.chooseTerm(id: entryWitnessTerm.id)
        #expect(writes(harness).isEmpty)
        #expect(controller.step == .value)
        #expect(controller.hasValue)
        await controller.handle(.submit)
        #expect(writes(harness).count == 1)
        #expect(written(harness)?.valueTermID == entryWitnessTerm.id)

        // Typing over the pick lets it go.
        controller.choose(propertyID: entryRole.id)
        controller.chooseTerm(id: entryWitnessTerm.id)
        controller.clearPickedValue()
        #expect(!controller.hasValue)
        await controller.handle(.submit)
        #expect(writes(harness).count == 1)
    }

    /// From the value step the property field changes the Property: a typed text or number stays
    /// for an editor of its kind and goes otherwise; Negative resets for another Property only.
    @Test func changingThePropertyInTheValueStep() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Miner", number: false)
        controller.setNegative(true)

        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.draft.value?.valueFields.valueText == "Miner")
        #expect(controller.isNegative)

        controller.choose(propertyID: entryNotes.id)
        #expect(controller.step == .value)
        #expect(controller.propertyLabel == "Notes")
        #expect(controller.draft.value?.valueFields.valueText == "Miner")
        #expect(!controller.isNegative)

        controller.choose(propertyID: entryAge.id)
        #expect(controller.draft.value?.valueFields.valueText == "")
        #expect(controller.editor == .number)

        controller.setText("42", number: true)
        controller.choose(propertyID: entryRole.id)
        #expect(controller.draft.value?.valueFields.valueIntegerText == "")
        #expect(controller.editor == .term)
    }

    @Test func propertyOptionsListOnlyWhatARowCanEdit() async throws {
        let harness = await harness()
        harness.controller.open(subjectID: personID)
        let labels = harness.controller.propertyOptions().map(\.label)
        #expect(labels.contains("Occupation") && labels.contains("Age"))
        #expect(!labels.contains("Name"))
    }

    // MARK: T-16

    @Test func newTermIsChosenButNotSaved() async throws {
        let harness = await harness()
        let controller = harness.controller
        var asked: ObservationNewTermDraft?
        controller.onNewTerm = { asked = $0 }
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryRole.id)
        // Role is a term Property: its value step can add a term to it.
        #expect(controller.step == .value)
        controller.beginNewTerm(label: "Cooper")
        #expect(asked == ObservationNewTermDraft(propertyID: entryRole.id, label: "Cooper"))

        let term = try await harness.model.addTerm(propertyID: entryRole.id, label: "Cooper")
        controller.finishNewTerm(term)
        #expect(controller.draft.value?.valueFields.valueTermID == term.id)
        #expect(writes(harness).isEmpty)
    }

    /// The graph model's side of New term: the sheet over the row, its confirm and its cancel.
    @Test func newTermSheetCreatesTheTermOrLeavesNone() async throws {
        let (model, store) = try await graphModel()
        let entry = model.entry
        entry.open(subjectID: personID)
        entry.choose(propertyID: entryRole.id)

        entry.beginNewTerm(label: "Cooper")
        #expect(model.sheet == .newTerm(ObservationNewTermDraft(propertyID: entryRole.id, label: "Cooper")))
        model.cancelSheet()
        #expect(model.sheet == nil)
        #expect(entry.draft.value?.valueFields.valueTermID == "")
        #expect(store.propertyTermsByProperty[entryRole.id]?.contains { $0.label == "Cooper" } != true)

        entry.beginNewTerm(label: " Cooper ")
        #expect(await model.confirmNewTerm())
        #expect(model.sheet == nil)
        let made = try #require(store.propertyTermsByProperty[entryRole.id]?.first { $0.label == "Cooper" })
        #expect(entry.draft.value?.valueFields.valueTermID == made.id)
    }

    // MARK: T-17

    @Test func unsavedEntryNamesTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        let entry = controller.draft.unsavedEntry(label: {
            L10n.EvidenceGraph.rowUnsavedLabel(property: controller.propertyLabel, subject: controller.subjectLabel)
        })
        #expect(entry.state() == nil)
        controller.setText("Hale farm", number: false)
        #expect(entry.state() == .dirty)
        #expect(entry.label() == "Occupation on John Hale")
        entry.discard()
        #expect(!controller.draft.isOpen)
    }

    // MARK: Reading

    /// What the document reads of the open row does not follow a keystroke, and is one read however
    /// many cards the graph has.
    @Test func typingDoesNotMoveWhatTheDocumentReads() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        let fired = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking { _ = controller.liveOpenRow } onChange: { fired.withLock { $0 = true } }
        controller.setText("H", number: false)
        controller.setText("Ha", number: false)
        #expect(!fired.withLock { $0 })
        // A step does.
        controller.back()
        #expect(fired.withLock { $0 })
    }

    /// What the graph's document asks per build: one read of the open row for all its cards, so a
    /// per-card read would multiply with the card count.
    @Test func theOpenRowIsOneReadWhateverTheCardCount() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        harness.snapshotReads = 0
        _ = controller.openRows(for: [personID])
        let one = harness.snapshotReads
        var ids = [personID]
        for index in 0..<6 {
            harness.addPerson(id: "sub-extra-\(index)", label: "Extra \(index)")
            ids.append("sub-extra-\(index)")
        }
        harness.snapshotReads = 0
        let rows = controller.openRows(for: ids)
        #expect(harness.snapshotReads == one)
        #expect(one <= 1)
        #expect(Array(rows.keys) == [personID])
    }

    // MARK: Card actions

    private func graphModel() async throws -> (EvidenceGraphModel, FakeStore) {
        let store = observationEntryStore(projectDir: projectDir, graphID: graphID)
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: "src-1", graphId: graphID, sourceSurface: .graph
        ))
        let model = EvidenceGraphModel(
            graphID: graphID, sourceID: "src-1", session: session, store: store, userID: "user-1"
        )
        await model.prepare()
        await model.entry.entry.warmTerms()
        return (model, store)
    }

    /// An action that stays on the graph ends the row; one that leaves it keeps the row for the
    /// unsaved-work question.
    @Test func cardActionsThatLeaveTheGraphKeepTheOpenRow() async throws {
        let (model, _) = try await graphModel()
        let entry = model.entry
        entry.open(subjectID: personID)
        entry.choose(propertyID: entryOccupation.id)
        entry.setText("Hale farm", number: false)
        #expect(entry.draft.unsavedEntry(label: { "" }).state() == .dirty)

        let location = model.performCardAction(subjectID: personID, actionID: EvidenceSubjectCard.promoteActionID)
        #expect(location != nil)
        #expect(entry.liveSubjectID == personID)
        #expect(entry.draft.unsavedEntry(label: { "" }).state() == .dirty)

        _ = model.performCardAction(subjectID: personID, actionID: EvidenceSubjectCard.editActionID)
        #expect(entry.liveSubjectID == nil)
    }
}
