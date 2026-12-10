import Foundation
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
        await controller.chooseBoolean(true)
        #expect(written(harness)?.valueBoolean == true)
        controller.choose(propertyID: entryCanRead.id)
        await controller.chooseBoolean(false)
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
    }

    // MARK: T-13

    @Test func goneSubjectClosesTheRow() async throws {
        let harness = await harness()
        let controller = harness.controller
        controller.open(subjectID: personID)
        controller.choose(propertyID: entryOccupation.id)
        #expect(controller.liveSubjectID == personID)
        harness.snapshot = EvidenceGraphSnapshot(graphId: graphID)
        #expect(controller.liveSubjectID == nil)
        #expect(controller.openRow(for: personID) == nil)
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
        // Role is a term Property the Person does not offer: the row has no Property to add a term to.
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
        let entry = model.entry!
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
}
