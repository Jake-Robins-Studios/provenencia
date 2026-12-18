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

    private func harness() async -> EvidenceCardEntryHarness {
        await EvidenceCardEntryHarness(projectDir: projectDir, graphID: graphID, personID: personID)
    }

    private func written(_ harness: EvidenceCardEntryHarness) -> CatalogObservation? {
        harness.store.observationsByGraph[graphID]?.last
    }

    // MARK: T-9

    @Test func savesOnTheSelectedCitationAndOpensAFreshRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        #expect(controller.liveSubjectID == personID)
        #expect(controller.step == .property)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.step == .value)
        controller.setText("Farmer", number: false)
        // The selection changed after the row was typed: the write follows the control at call time.
        harness.citationID = "cit-2"
        await controller.submit()
        #expect(writes(harness.store) == ["addObservationsToCitation citationID=cit-2 observations=1"])
        #expect(written(harness)?.valueText == "Farmer")
        #expect(written(harness)?.propertyID == entryOccupation.id)
        // A fresh row on the same Subject, property step.
        #expect(controller.liveSubjectID == personID)
        #expect(controller.step == .property)
        #expect(controller.draft.value?.values.propertyID == "")
        #expect(controller.draft.error == nil)
    }

    /// A save is spoken at its start and again with the row it wrote, as the card speaks that row.
    @Test func aSaveSpeaksItsStartAndTheSavedRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        await controller.submit()
        #expect(harness.announced == [L10n.string(L10n.EvidenceGraph.rowSaving), "Occupation, Farmer"])
    }

    @Test func negativeIsSavedAndResets() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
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
        #expect(writes(harness.store).count == 1)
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
        #expect(writes(harness.store).count == 1)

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
        controller.open(.add(subjectID: personID))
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
        #expect(writes(harness.store).count == 4)
    }

    // MARK: T-11

    @Test func refusalsKeepTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryAge.id)
        controller.setText("forty", number: true)
        await controller.submit()
        let refusal = ObservationEntryRefusal.value(.invalidInteger).message
        #expect(writes(harness.store).isEmpty)
        #expect(controller.draft.error == refusal)
        #expect(controller.draft.value?.values.valueFields.valueIntegerText == "forty")
        #expect(harness.announced == [refusal])
        #expect(controller.step == .value)

        controller.setText("42", number: true)
        #expect(controller.draft.error == nil)
        harness.store.addObservationsToCitationError = WriteFailed()
        await controller.submit()
        #expect(controller.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(controller.draft.value?.values.valueFields.valueIntegerText == "42")
        harness.store.addObservationsToCitationError = nil
        await controller.submit()
        #expect(written(harness)?.valueInteger == 42)

        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        harness.citationID = nil
        let before = writes(harness.store).count
        await controller.submit()
        #expect(writes(harness.store).count == before)
        #expect(controller.draft.error == L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation))
    }

    // MARK: T-12

    @Test func propertyAloneIsNotDirty() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.draft.isOpen && !controller.draft.isDirty)
        controller.setText("Farm", number: false)
        #expect(controller.draft.isDirty)
        controller.setText("   ", number: false)
        #expect(!controller.draft.isDirty)
        // Return on an empty text value writes nothing.
        await controller.handle(.submit)
        #expect(writes(harness.store).isEmpty)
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
        controller.open(.add(subjectID: personID))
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
        other.controller.open(.add(subjectID: personID))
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

        controller.open(.add(subjectID: personID))
        selection.select(personID)
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == personID)

        selection.select("other")
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == nil)

        controller.open(.add(subjectID: personID))
        selection.select(nil)
        controller.selectionChanged(to: selection)
        #expect(controller.liveSubjectID == nil)

        controller.open(.add(subjectID: personID))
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
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        var selection = GraphCanvasSelection()
        selection.select("other")
        controller.selectionChanged(to: selection)
        hold.release()
        _ = await saving.value
        #expect(writes(harness.store).count == 1)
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
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        controller.open(.add(subjectID: "sub-person-2"))
        // Nothing moved yet: the row is still the one saving.
        #expect(controller.liveSubjectID == personID)
        hold.release()
        _ = await saving.value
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
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        controller.close()
        hold.release()
        _ = await saving.value
        #expect(controller.liveSubjectID == nil)
        #expect(harness.announced.last == L10n.Errors.message(for: WriteFailed()))
    }

    /// A failed save of a value the sheet edits is spoken by the sheet's callout, not the controller.
    @Test func aFailedSheetSaveIsNotAnnouncedByTheController() async throws {
        let harness = await harness()
        let controller = harness.controller
        harness.store.addObservationsToCitationError = WriteFailed()
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryBirthDate.id)
        var date = DateValueDraft.empty()
        date.startYear = 1840
        controller.setDate(date)
        #expect(controller.isInSheet)
        _ = await controller.submit()
        #expect(controller.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(controller.liveOpenRow?.row.error == nil)
        #expect(!harness.announced.contains(L10n.Errors.message(for: WriteFailed())))

        // On the card the same failure is spoken.
        controller.close()
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farmer", number: false)
        _ = await controller.submit()
        #expect(harness.announced.last == L10n.Errors.message(for: WriteFailed()))
    }

    // MARK: Steps

    @Test func escapeInTheValueStepGoesBackKeepingTheProperty() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Hale", number: false)
        await controller.handle(.cancel)
        #expect(controller.step == .property)
        #expect(controller.hasProperty)
        #expect(controller.propertyLabel == "Occupation")
        // Return goes forward again, with the value empty.
        await controller.handle(.submit)
        #expect(controller.step == .value)
        #expect(controller.draft.value?.values.valueFields.valueText == "")
        // Escape in the property step closes the row.
        await controller.handle(.cancel)
        await controller.handle(.cancel)
        #expect(controller.liveSubjectID == nil)
    }

    /// A picked term or yes or no is the draft's value until Return; it does not save.
    @Test func aPickedTermWaitsForReturn() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryRole.id)
        controller.chooseTerm(id: entryWitnessTerm.id)
        #expect(writes(harness.store).isEmpty)
        #expect(controller.step == .value)
        #expect(controller.hasValue)
        await controller.handle(.submit)
        #expect(writes(harness.store).count == 1)
        #expect(written(harness)?.valueTermID == entryWitnessTerm.id)

        // Typing over the pick lets it go.
        controller.choose(propertyID: entryRole.id)
        controller.chooseTerm(id: entryWitnessTerm.id)
        controller.clearPickedValue()
        #expect(!controller.hasValue)
        await controller.handle(.submit)
        #expect(writes(harness.store).count == 1)
    }

    @Test func propertyOptionsListOnlyWhatTheCardEdits() async throws {
        let harness = await harness()
        harness.controller.open(.add(subjectID: personID))
        let labels = harness.controller.propertyOptions().map(\.label)
        #expect(labels.contains("Occupation") && labels.contains("Age"))
        #expect(labels.contains("Name") && labels.contains("Birth date"))
        // A picture is listed only where the selected Citation's file takes a region.
        #expect(!labels.contains("Likeness"))
        harness.capabilities = ArtifactViewerKind.pdf.locatorCapabilities
        #expect(harness.controller.propertyOptions().map(\.label).contains("Likeness"))
        harness.capabilities = ArtifactViewerKind.image.locatorCapabilities
        #expect(harness.controller.propertyOptions().map(\.label).contains("Likeness"))
        harness.capabilities = ArtifactViewerKind.audio.locatorCapabilities
        #expect(!harness.controller.propertyOptions().map(\.label).contains("Likeness"))
    }

    @Test func aPictureRowRefuses() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryLikeness.id)
        controller.refuseSheet("x")
        #expect(controller.step == .property)
        #expect(controller.draft.value?.values.propertyID == entryLikeness.id)
        #expect(controller.draft.error == "x")
        #expect(controller.liveOpenRow?.row.error == "x")
        // Typing in the property step lets the message go.
        controller.clearError()
        #expect(controller.draft.error == nil)

        // A picture write whose cut fails keeps the row with the composer's words.
        controller.choose(propertyID: entryLikeness.id)
        var picture = DepictionValueDraft.empty()
        _ = picture.locator.setRegion(
            RegionFixtures.rectangle(0.1, 0.1, 0.5, 0.5), capabilities: ArtifactViewerKind.image.locatorCapabilities,
            viewerPage: 1
        )
        controller.setPicture(picture)
        harness.drawing = DepictionDrawing(viewer: ArtifactViewerModel(store: harness.store))
        harness.drawing?.attach { DepictionDrawing.unattachedInput }
        #expect(await controller.submit() == false)
        #expect(controller.draft.error == L10n.string(L10n.Depiction.renderFailed))
        #expect(writes(harness.store).isEmpty)
        // No picture sheet to cut from: no write, and the generic message.
        harness.drawing = nil
        #expect(await controller.submit() == false)
        #expect(controller.draft.error == L10n.string(L10n.EvidenceGraph.observationSaveFailed))
        #expect(writes(harness.store).isEmpty)
        controller.setText("a", number: false)
        #expect(controller.draft.error == nil)
    }

    // MARK: T-16

    @Test func newTermIsChosenButNotSaved() async throws {
        let harness = await harness()
        let controller = harness.controller
        var asked: ObservationNewTermDraft?
        controller.onNewTerm = { asked = $0 }
        controller.open(.add(subjectID: personID))
        controller.choose(propertyID: entryRole.id)
        // Role is a term Property: its value step can add a term to it.
        #expect(controller.step == .value)
        controller.beginNewTerm(label: "Cooper")
        #expect(asked == ObservationNewTermDraft(propertyID: entryRole.id, label: "Cooper"))

        let term = try await harness.model.addTerm(propertyID: entryRole.id, label: "Cooper")
        controller.finishNewTerm(term)
        #expect(controller.draft.value?.values.valueFields.valueTermID == term.id)
        #expect(writes(harness.store).isEmpty)
    }

    /// The graph model's side of New term: the sheet over the row, its confirm and its cancel.
    @Test func newTermSheetCreatesTheTermOrLeavesNone() async throws {
        let (model, store) = try await entryGraphModel(projectDir: projectDir, graphID: graphID)
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryRole.id)

        entry.beginNewTerm(label: "Cooper")
        #expect(model.sheet == .newTerm(ObservationNewTermDraft(propertyID: entryRole.id, label: "Cooper")))
        model.cancelSheet()
        #expect(model.sheet == nil)
        #expect(entry.draft.value?.values.valueFields.valueTermID == "")
        #expect(store.propertyTermsByProperty[entryRole.id]?.contains { $0.label == "Cooper" } != true)

        entry.beginNewTerm(label: " Cooper ")
        #expect(await model.confirmNewTerm())
        #expect(model.sheet == nil)
        let made = try #require(store.propertyTermsByProperty[entryRole.id]?.first { $0.label == "Cooper" })
        // Add also saves the row with the new term, as a term picked with Return does (user, 2026-12-18).
        #expect(writes(store) == ["addObservationsToCitation citationID=cit-1 observations=1"])
        let saved = try #require(store.observationsByGraph[graphID]?.last)
        #expect(saved.propertyID == entryRole.id)
        #expect(saved.valueTermID == made.id)
        // A fresh row on the same Subject, property step.
        #expect(entry.liveSubjectID == personID)
        #expect(entry.step == .property)
    }

    /// Add term's save as Return's: a refused save keeps the row with its error and the new term; on an
    /// edit, the saved row takes the new term and the row closes.
    @Test func newTermSaveKeepsARefusedRowAndSavesAnEdit() async throws {
        let (model, store) = try await entryGraphModel(
            projectDir: projectDir, graphID: graphID,
            observations: [
                entryObservation(
                    id: "obs-role", citationID: "cit-1", subjectID: personID, property: entryRole,
                    valueTermID: entryWitnessTerm.id
                ),
            ]
        )
        let entry = model.entry

        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryRole.id)
        store.addObservationsToCitationError = WriteFailed()
        entry.beginNewTerm(label: "Cooper")
        #expect(await model.confirmNewTerm())
        #expect(model.sheet == nil)
        let cooper = try #require(store.propertyTermsByProperty[entryRole.id]?.first { $0.label == "Cooper" })
        #expect(entry.draft.isOpen)
        #expect(entry.step == .value)
        #expect(entry.draft.value?.values.valueFields.valueTermID == cooper.id)
        #expect(entry.draft.error == L10n.Errors.message(for: WriteFailed()))
        entry.close()

        store.addObservationsToCitationError = nil
        #expect(entry.open(.edit(observationID: "obs-role", subjectID: personID)))
        entry.beginNewTerm(label: "Sponsor")
        #expect(await model.confirmNewTerm())
        let sponsor = try #require(store.propertyTermsByProperty[entryRole.id]?.first { $0.label == "Sponsor" })
        let call = try #require(updates(store).last)
        #expect(call.observation.id == "obs-role")
        #expect(call.observation.valueTermID == sponsor.id)
        #expect(!entry.draft.isOpen)
    }

    // MARK: T-17

    @Test func unsavedEntryNamesTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(.add(subjectID: personID))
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
        controller.open(.add(subjectID: personID))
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
        controller.open(.add(subjectID: personID))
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

    /// An action that stays on the graph ends the row; one that leaves it keeps the row for the
    /// unsaved-work question.
    @Test func cardActionsThatLeaveTheGraphKeepTheOpenRow() async throws {
        let (model, _) = try await entryGraphModel(projectDir: projectDir, graphID: graphID)
        let entry = model.entry
        entry.open(.add(subjectID: personID))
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

    // MARK: Editing a saved row

    /// Age 42 on `cit-1`, Occupation Farmer on `cit-2`, a Birth date abt. 1838 on `cit-1`, a Name
    /// "John Hale" with no parts on `cit-2` and a Likeness on `cit-1`, on the Person.
    private func editHarness() async -> EvidenceCardEntryHarness {
        await EvidenceCardEntryHarness(
            projectDir: projectDir, graphID: graphID, personID: personID,
            observations: [
                entryObservation(
                    id: "obs-age", citationID: "cit-1", subjectID: personID, property: entryAge, valueInteger: 42
                ),
                entryObservation(
                    id: "obs-occupation", citationID: "cit-2", subjectID: personID, property: entryOccupation,
                    valueText: "Farmer"
                ),
            ] + entrySavedValueObservations(subjectID: personID)
        )
    }

    @Test func anEditOpensOnTheSavedValues() async throws {
        let harness = await editHarness()
        let controller = harness.controller
        let revealed = controller.revealRequest
        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        #expect(controller.step == .value)
        #expect(controller.draft.value?.values.propertyID == entryAge.id)
        #expect(controller.draft.value?.values.valueFields.valueIntegerText == "42")
        #expect(controller.editingObservationID == "obs-age")
        #expect(controller.liveOpenRow?.row.observationID == "obs-age")
        #expect(controller.liveOpenRow?.subjectID == personID)
        #expect(!controller.draft.isDirty)
        #expect(controller.revealRequest == revealed + 1)

        // A row that is not there does not open; the open edit stays.
        #expect(!controller.open(.edit(observationID: "obs-none", subjectID: personID)))
        #expect(controller.editingObservationID == "obs-age")

        // The same row just takes focus.
        let shown = controller.draft.showRequest
        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        #expect(controller.draft.showRequest == shown + 1)
        #expect(controller.revealRequest == revealed + 1)

        // A new row on the card ends the edit, with no question.
        #expect(controller.open(.add(subjectID: personID)))
        #expect(controller.editingObservationID == nil)
        #expect(controller.step == .property)
        #expect(controller.draft.value?.target == .add(subjectID: personID))
        #expect(controller.liveOpenRow?.row.observationID == nil)
    }

    // MARK: The value sheet

    /// The sheet the controller asked for, in order.
    private final class SheetRecorder {
        var asked: [EvidenceCardValueSheet] = []
    }

    private func recorder(_ controller: EvidenceCardEntryController) -> SheetRecorder {
        let recorder = SheetRecorder()
        controller.onValueSheet = { recorder.asked.append($0) }
        return recorder
    }

    @Test func aNameOrDatePropertyAsksForTheSheet() async throws {
        let harness = await harness()
        let controller = harness.controller
        let sheets = recorder(controller)
        controller.open(.add(subjectID: personID))
        #expect(sheets.asked.isEmpty)
        #expect(controller.liveOpenRow?.row.inSheet == false)

        controller.choose(propertyID: entryBirthDate.id)
        #expect(controller.step == .value)
        #expect(sheets.asked == [
            EvidenceCardValueSheet(target: .add(subjectID: personID), propertyID: entryBirthDate.id, kind: .date),
        ])
        #expect(controller.liveOpenRow?.row.inSheet == true)
        #expect(controller.liveOpenRow?.row.savedValue == nil)
        #expect(!controller.hasValue)
        var date = DateValueDraft.empty()
        date.startYear = 1840
        controller.setDate(date)
        #expect(controller.hasValue)
        #expect(controller.draft.isDirty)

        // Cancel goes back to the property step with the Property kept and the value let go.
        #expect(controller.cancelValueSheet())
        #expect(controller.step == .property)
        #expect(controller.draft.value?.values.propertyID == entryBirthDate.id)
        #expect(!controller.hasValue)
        #expect(controller.liveOpenRow?.row.inSheet == false)
        // Return on the kept Property asks again, empty.
        #expect(await controller.handle(.submit))
        #expect(sheets.asked.count == 2)
        #expect(controller.step == .value && !controller.hasValue)

        // A name asks for its own sheet.
        controller.back()
        controller.choose(propertyID: entryName.id)
        #expect(sheets.asked.last?.kind == .name)
        // Nothing to save: Save is the row's Return, which does nothing without a value.
        #expect(await controller.handle(.submit) == false)
        #expect(writes(harness.store).isEmpty)
    }

    @Test func anEditOfANameOrDateOpensTheSheet() async throws {
        let harness = await editHarness()
        let controller = harness.controller
        let sheets = recorder(controller)
        #expect(controller.open(.edit(observationID: "obs-birth", subjectID: personID)))
        #expect(controller.step == .value)
        #expect(sheets.asked == [
            EvidenceCardValueSheet(
                target: .edit(observationID: "obs-birth", subjectID: personID),
                propertyID: entryBirthDate.id, kind: .date
            ),
        ])
        #expect(controller.liveOpenRow?.row.inSheet == true)
        #expect(controller.liveOpenRow?.row.savedValue == .text(DateValueDisplay.string(
            for: CatalogDateValueInput(kind: "point", qualifier: DateQualifier.about, startYear: 1838),
            locale: .autoupdatingCurrent
        )))
        if case .text(let words)? = controller.liveOpenRow?.row.savedValue {
            #expect(words.hasSuffix("1838"))
        } else {
            Issue.record("the saved date is shown as words")
        }
        #expect(!controller.draft.isDirty)
        // Cancel on an edit closes the row.
        #expect(controller.cancelValueSheet())
        #expect(controller.liveSubjectID == nil)

        #expect(controller.open(.edit(observationID: "obs-name", subjectID: personID)))
        #expect(sheets.asked.last?.kind == .name)
        #expect(controller.draft.value?.values.valueFields.nameDraft.form == "John Hale")

        // A picture asks for its sheet too, and the open row shows its saved image.
        #expect(controller.open(.edit(observationID: "obs-likeness", subjectID: personID)))
        #expect(sheets.asked.last?.kind == .depiction)
        #expect(controller.editingObservationID == "obs-likeness")
        #expect(controller.liveOpenRow?.row.savedValue == .likeness(relPath: "objects/likeness.png"))

        // A new row's Property list marks the Properties a sheet follows.
        controller.open(.add(subjectID: personID))
        #expect(controller.liveOpenRow?.row.savedValue == nil)
        #expect(controller.sheetPropertyIDs() == [entryName.id, entryBirthDate.id])
        harness.capabilities = ArtifactViewerKind.pdf.locatorCapabilities
        #expect(controller.sheetPropertyIDs() == [entryName.id, entryBirthDate.id, entryLikeness.id])
    }

    @Test func anEditSavesOnItsOwnCitationAndCloses() async throws {
        let harness = await editHarness()
        let controller = harness.controller
        #expect(harness.citationID == "cit-1")
        #expect(controller.open(.edit(observationID: "obs-occupation", subjectID: personID)))
        controller.setText("Miner", number: false)
        await controller.submit()
        let call = try #require(updates(harness.store).last)
        #expect(call.observation.citationID == "cit-2")
        #expect(call.observation.id == "obs-occupation")
        #expect(call.observation.valueText == "Miner")
        #expect(harness.store.script.calls(CoreMethod.addObservationsToCitation).isEmpty)
        #expect(!controller.draft.isOpen)
        #expect(controller.liveSubjectID == nil)
        #expect(controller.liveView == nil)
        #expect(harness.announced == [L10n.string(L10n.EvidenceGraph.rowSaving), "Occupation, Miner"])

        // A failed save keeps the row, its error and what was typed.
        #expect(controller.open(.edit(observationID: "obs-occupation", subjectID: personID)))
        harness.store.script.fail(CoreMethod.updateObservation, with: WriteFailed())
        controller.setText("Weaver", number: false)
        await controller.submit()
        #expect(controller.draft.isOpen)
        #expect(controller.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(controller.draft.value?.values.valueFields.valueText == "Weaver")

        // The Observation left the graph: the row reads closed.
        harness.snapshot.subjects[0].observations.removeAll { $0.id == "obs-occupation" }
        #expect(!controller.draft.isOpen)
        #expect(controller.liveSubjectID == nil)
        #expect(controller.editingObservationID == nil)
    }

    @Test func anUnchangedEditWritesNothingAndEscapeCancels() async throws {
        let harness = await editHarness()
        let controller = harness.controller
        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        await controller.handle(.submit)
        #expect(!controller.draft.isOpen)
        #expect(updates(harness.store).isEmpty)

        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        controller.setText("43", number: true)
        await controller.handle(.cancel)
        #expect(!controller.draft.isOpen)
        #expect(updates(harness.store).isEmpty)

        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        controller.setText("", number: true)
        await controller.handle(.submit)
        #expect(controller.draft.isOpen)
        #expect(updates(harness.store).isEmpty)

        // A value that cannot be saved stays open with the refusal.
        controller.setText("forty", number: true)
        await controller.submit()
        #expect(controller.draft.isOpen)
        #expect(controller.draft.error != nil)
        #expect(updates(harness.store).isEmpty)
    }

    @Test func aNegativeFlipIsUnsavedWorkOnAnEdit() async throws {
        let harness = await editHarness()
        let controller = harness.controller
        #expect(controller.open(.edit(observationID: "obs-occupation", subjectID: personID)))
        #expect(controller.offersNegative)
        #expect(controller.draft.unsavedEntry(label: { "" }).state() == nil)
        controller.setNegative(true)
        #expect(controller.draft.isDirty)
        #expect(controller.draft.unsavedEntry(label: { "" }).state() == .dirty)
        await controller.submit()
        let call = try #require(updates(harness.store).last)
        #expect(call.observation.polarity == ObservationPolarity.negative.rawValue)
        #expect(call.observation.valueText == "Farmer")

        // A new row with only Negative checked is not unsaved work.
        #expect(controller.open(.add(subjectID: personID)))
        controller.choose(propertyID: entryOccupation.id)
        controller.setNegative(true)
        #expect(!controller.draft.isDirty)
    }

    /// A term row and a yes-or-no row edit as a text row does: the pick is the value, written on the
    /// row's own Citation; a Return with nothing changed writes nothing.
    @Test func aTermRowAndAYesOrNoRowEdit() async throws {
        let harness = await EvidenceCardEntryHarness(
            projectDir: projectDir, graphID: graphID, personID: personID,
            observations: [
                entryObservation(
                    id: "obs-role", citationID: "cit-2", subjectID: personID, property: entryRole,
                    valueTermID: entryWitnessTerm.id
                ),
                entryObservation(
                    id: "obs-can-read", citationID: "cit-1", subjectID: personID, property: entryCanRead,
                    valueBoolean: true
                ),
            ]
        )
        let controller = harness.controller
        let other = try await harness.model.addTerm(propertyID: entryRole.id, label: "Cooper")

        // Return on either row, unchanged, writes nothing.
        #expect(controller.open(.edit(observationID: "obs-role", subjectID: personID)))
        await controller.handle(.submit)
        #expect(!controller.draft.isOpen)
        #expect(controller.open(.edit(observationID: "obs-can-read", subjectID: personID)))
        await controller.handle(.submit)
        #expect(!controller.draft.isOpen)
        #expect(updates(harness.store).isEmpty)

        // A term pick is written on the row's own Citation.
        #expect(controller.open(.edit(observationID: "obs-role", subjectID: personID)))
        controller.chooseTerm(id: other.id)
        await controller.submit()
        let role = try #require(updates(harness.store).last)
        #expect(role.observation.id == "obs-role")
        #expect(role.observation.citationID == "cit-2")
        #expect(role.observation.valueTermID == other.id)
        #expect(!controller.draft.isOpen)

        // A yes turned to a no is written on its own.
        #expect(controller.open(.edit(observationID: "obs-can-read", subjectID: personID)))
        controller.chooseBoolean(false)
        await controller.submit()
        let read = try #require(updates(harness.store).last)
        #expect(read.observation.id == "obs-can-read")
        #expect(read.observation.citationID == "cit-1")
        #expect(read.observation.valueBoolean == false)
        #expect(updates(harness.store).count == 2)
    }

    @Test func anEditEndsAnotherRowAndWaitsForASave() async throws {
        let harness = await editHarness()
        harness.addPerson(id: "sub-person-2", label: "Mary Hale")
        let controller = harness.controller
        controller.open(.add(subjectID: "sub-person-2"))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farm", number: false)
        #expect(controller.draft.isDirty)
        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        #expect(controller.liveSubjectID == personID)
        #expect(controller.editingObservationID == "obs-age")

        // Mid-save the edit waits, and opens when the save ends.
        controller.open(.add(subjectID: "sub-person-2"))
        controller.choose(propertyID: entryOccupation.id)
        controller.setText("Farm", number: false)
        let hold = harness.store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        let saving = Task { await controller.submit() }
        await hold.untilSuspended(1)
        #expect(controller.open(.edit(observationID: "obs-age", subjectID: personID)))
        #expect(controller.liveSubjectID == "sub-person-2")
        hold.release()
        _ = await saving.value
        #expect(controller.liveSubjectID == personID)
        #expect(controller.editingObservationID == "obs-age")
        #expect(controller.step == .value)
    }
}
