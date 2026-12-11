import AppKit
import Foundation
import Testing
@testable import Provenencia

/// The graph model's side of the picture sheet: it opens on the selected Citation or the row's own,
/// holds the drawing, saves the picture through the open row and drops it when the sheet leaves.
@Suite(.serialized)
@MainActor
struct EvidenceGraphPictureSheetTests {
    private let projectDir = "/tmp/evidence-graph-picture-sheet.provenencia"
    private let graphID = "g-1"
    private let personID = "sub-person-1"
    private var drawn: ArtifactRegionDraft { RegionFixtures.rectangle(0.3, 0.3, 0.7, 0.7) }

    /// `art-0` a PDF (`cit-1` on page 23, `cit-2` with none), a photo `art-1` with `cit-5` and an audio file with `cit-6`.
    private func graphModel(
        observations: [CatalogObservation] = [], citations: Bool = true, extraCitations: [CatalogCitation] = []
    ) async throws -> (EvidenceGraphModel, FakeStore) {
        try await entryGraphModel(
            projectDir: projectDir, graphID: graphID, observations: observations,
            artifactMediaType: "application/pdf",
            extraArtifacts: entryPictureArtifacts(), extraCitations: (citations ? entryPictureCitations() : []) + extraCitations
        )
    }

    private var saved: [CatalogObservation] {
        entrySavedValueObservations(subjectID: personID) + entryPictureObservations(subjectID: personID)
    }

    private func select(
        _ citationID: String, onArtifact artifactID: String, in model: EvidenceGraphModel
    ) async {
        model.citations.selectCitation(citationID, onArtifact: artifactID)
        model.citations.warmShownCitations()
        let key = CatalogQueryKey.citationsByArtifact(
            project: model.session.projectKey, graphId: graphID, artifactId: artifactID
        )
        _ = await model.session.readyValue(key) as [CatalogListedCitation]?
    }

    /// The picture sheet once its file has loaded, with an image in its viewer to cut from.
    private func loadedPicture(_ model: EvidenceGraphModel) async throws -> EvidenceCardPictureSheet {
        let picture = try #require(model.pictureSheet)
        await picture.loadTask?.value
        picture.drawing.viewer.installImageForTesting(try ArtifactFileFixtures.blankImage(width: 8, height: 8))
        return picture
    }

    @Test func aNewPictureSavesWithItsImage() async throws {
        let (model, store) = try await graphModel()
        await select("cit-5", onArtifact: "art-1", in: model)
        let entry = model.entry
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryLikeness.id)
        #expect(model.sheet == .rowValue(EvidenceCardValueSheet(
            target: .add(subjectID: personID), propertyID: entryLikeness.id, kind: .depiction
        )))
        let picture = try await loadedPicture(model)
        #expect(!model.rowSheetState.canConfirm)
        // The photo shows whole: no page, the whole-photo shortcut and no citation region.
        #expect(picture.drawing.input.citationPage == nil)
        #expect(L10n.string(picture.drawing.input.wholeFileTitle) == L10n.string(L10n.CitationComposer.depictionUseWholePhoto))
        #expect(picture.drawing.input.citationBoundingRegion == nil)

        picture.armedTool = .rectangle
        #expect(picture.commit(drawn))
        #expect(picture.armedTool == nil)
        #expect(entry.draft.value?.values.valueFields.depictionDraft.hasRegion == true)
        #expect(model.rowSheetState.canConfirm && model.rowSheetState.isDirty)

        #expect(await model.confirmRowValue())
        #expect(writes(store) == ["addObservationsToCitation citationID=cit-5 observations=1 depiction=1 depictionFile=present"])
        let savedRow = try #require(store.observationsByGraph[graphID]?.last)
        #expect(CitationLocatorDraft.decode(savedRow.depiction?.regionJSON ?? "").region == drawn)
        #expect(savedRow.depiction?.imageRelPath.isEmpty == false)
        #expect(model.sheet == nil && model.pictureSheet == nil)
        // A fresh row on the same Subject, in its property step.
        #expect(entry.liveSubjectID == personID && entry.step == .property)
        #expect(entry.draft.value?.values.propertyID == "")
    }

    @Test func aCitationWithNoPageRefuses() async throws {
        let (model, _) = try await graphModel()
        let entry = model.entry
        await select("cit-2", onArtifact: "art-0", in: model)
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryLikeness.id)
        #expect(model.sheet == nil && model.pictureSheet == nil)
        #expect(entry.step == .property)
        #expect(entry.draft.value?.values.propertyID == entryLikeness.id)
        #expect(entry.draft.error == L10n.string(L10n.Depiction.needsPage))

        // An Artifact that lists no Citation: the row asks for one.
        let (empty, _) = try await graphModel(citations: false)
        await select("", onArtifact: "art-1", in: empty)
        #expect(empty.citations.selectedCitationID == nil)
        empty.entry.open(.add(subjectID: personID))
        empty.entry.choose(propertyID: entryLikeness.id)
        #expect(empty.sheet == nil)
        #expect(empty.entry.draft.error == L10n.string(L10n.EvidenceGraph.addPropertyNeedsCitation))
    }

    @Test func editingAPicture() async throws {
        let (model, store) = try await graphModel(observations: saved)
        let entry = model.entry
        let location = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-likeness")
        )
        #expect(location == nil)
        #expect(model.sheet == .rowValue(EvidenceCardValueSheet(
            target: .edit(observationID: "obs-likeness", subjectID: personID),
            propertyID: entryLikeness.id, kind: .depiction
        )))
        await model.selectRowCitation(subjectID: personID, observationID: "obs-likeness")
        #expect(model.citations.selectedCitationID == "cit-1")
        #expect(entry.liveOpenRow?.row.savedValue == .likeness(relPath: "objects/likeness.png"))
        let picture = try await loadedPicture(model)
        #expect(picture.drawing.input.citationPage == 23)

        // Nothing changed: nothing is written and the row closes.
        #expect(!model.rowSheetState.isDirty)
        #expect(await model.confirmRowValue())
        #expect(writes(store).isEmpty && updates(store).isEmpty)
        #expect(model.sheet == nil && model.pictureSheet == nil && entry.liveSubjectID == nil)

        // Cancel closes the row as it was.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-likeness")
        )
        #expect(model.pictureSheet != nil)
        model.cancelSheet()
        #expect(model.sheet == nil && model.pictureSheet == nil && entry.liveSubjectID == nil)
        #expect(writes(store).isEmpty && updates(store).isEmpty)

        // A negative picture on the photo, redrawn: one update with the image, still negative.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-photo-likeness")
        )
        await select("cit-5", onArtifact: "art-1", in: model)
        let photo = try await loadedPicture(model)
        #expect(photo.commit(drawn))
        #expect(model.rowSheetState.isDirty)
        #expect(await model.confirmRowValue())
        let calls = updates(store)
        #expect(calls.count == 1)
        #expect(calls.first?.depictionInput != nil && calls.first?.depictionFileWasPresent == true)
        #expect(calls.first?.observation.polarity == ObservationPolarity.negative.rawValue)
        #expect(calls.first?.observation.citationID == "cit-5")
        #expect(model.sheet == nil && entry.liveSubjectID == nil)
    }

    @Test func theNoticeFollowsTheCaption() async throws {
        let (model, _) = try await graphModel()
        await select("cit-5", onArtifact: "art-1", in: model)
        model.entry.open(.add(subjectID: personID))
        model.entry.choose(propertyID: entryLikeness.id)
        let picture = try #require(model.pictureSheet)
        await picture.loadTask?.value
        // The file is not in the project: the viewer shows nothing to cut.
        #expect(picture.notice?.tone == .danger)
        #expect(picture.drawing.captionState == .cannotCut)

        picture.drawing.viewer.installImageForTesting(try ArtifactFileFixtures.blankImage(width: 8, height: 8))
        #expect(picture.notice?.tone == .info)
        #expect(picture.notice?.message.key == L10n.Depiction.hint.key)
        #expect(picture.commit(drawn))
        #expect(picture.notice == nil)

        #expect(EvidenceCardPictureSheet.notice(for: .cutFailed)?.tone == .danger)
        #expect(EvidenceCardPictureSheet.notice(for: .needsPage)?.tone == .warning)
        #expect(EvidenceCardPictureSheet.notice(for: .hidden)?.tone == .warning)
        #expect(EvidenceCardPictureSheet.notice(for: .redrawn) == nil)
    }

    @Test func theSaveGate() async throws {
        let (model, store) = try await graphModel(observations: saved)
        let entry = model.entry
        // A file that cannot be cut keeps Save off.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-photo-likeness")
        )
        let photo = try #require(model.pictureSheet)
        await photo.loadTask?.value
        #expect(photo.drawing.captionState == .cannotCut)
        model.cancelSheet()

        // A new row with a drawn rectangle whose file is gone: Save is off too.
        await select("cit-5", onArtifact: "art-1", in: model)
        entry.open(.add(subjectID: personID))
        entry.choose(propertyID: entryLikeness.id)
        let lost = try await loadedPicture(model)
        #expect(lost.commit(drawn))
        #expect(model.rowSheetState.canConfirm)
        lost.drawing.viewer.unload()
        #expect(!model.rowSheetState.canConfirm)
        model.cancelSheet()

        // A Citation that lost its page: the row's own words, in a warning, and Save off.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-nopage-likeness")
        )
        let nopage = try #require(model.pictureSheet)
        await nopage.loadTask?.value
        #expect(nopage.drawing.captionState == .needsPage)
        #expect(nopage.notice?.tone == .warning)
        #expect(nopage.notice?.message.key == L10n.Depiction.needsPage.key)
        #expect(!model.rowSheetState.canConfirm)
        #expect(!nopage.useWholeFile())
        model.cancelSheet()

        // A failed write keeps the sheet, the rectangle and the engine's message.
        _ = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-photo-likeness")
        )
        let again = try await loadedPicture(model)
        #expect(again.commit(drawn))
        #expect(model.rowSheetState.canConfirm)
        store.script.fail(CoreMethod.updateObservation, with: WriteFailed())
        #expect(await model.confirmRowValue() == false)
        #expect(model.pictureSheet === again && model.sheet != nil)
        #expect(entry.draft.error == L10n.Errors.message(for: WriteFailed()))
        #expect(entry.draft.value?.values.valueFields.depictionDraft.hasRegion == true)
    }

    @Test func noNoticeShowsBeforeTheFileHasLoaded() async throws {
        let (model, _) = try await graphModel(observations: saved)
        let editing = model.performCardAction(
            subjectID: personID, actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-photo-likeness")
        )
        #expect(editing == nil)
        let edit = try #require(model.pictureSheet)
        #expect(edit.notice == nil)
        await edit.loadTask?.value
        #expect(edit.notice?.tone == .danger)
        model.cancelSheet()

        await select("cit-5", onArtifact: "art-1", in: model)
        model.entry.open(.add(subjectID: personID))
        model.entry.choose(propertyID: entryLikeness.id)
        let added = try #require(model.pictureSheet)
        #expect(added.notice == nil)
        await added.loadTask?.value
        #expect(added.notice?.tone == .danger)
    }

    @Test func theShortcutsAndALostFileGateSave() async throws {
        let (model, _) = try await graphModel()
        await select("cit-5", onArtifact: "art-1", in: model)
        model.entry.open(.add(subjectID: personID))
        model.entry.choose(propertyID: entryLikeness.id)
        let picture = try await loadedPicture(model)
        #expect(!model.rowSheetState.canConfirm)
        #expect(picture.useWholeFile())
        #expect(model.entry.draft.value?.values.valueFields.depictionDraft.locator.region == ArtifactRegionDraft.whole)
        #expect(model.rowSheetState.canConfirm)
        picture.drawing.viewer.unload()
        #expect(picture.notice?.tone == .danger)
        #expect(!model.rowSheetState.canConfirm)
    }

    @Test func theCitationRegionShortcut() async throws {
        let withRegion = CatalogCitation(
            id: "cit-7", ref: "CIT-7", artifactID: "art-1",
            locatorJSON: entryLocatorJSON(page: nil, region: entryLikenessRegion), transcription: "",
            description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let (model, _) = try await graphModel(extraCitations: [withRegion])
        await select("cit-7", onArtifact: "art-1", in: model)
        model.entry.open(.add(subjectID: personID))
        model.entry.choose(propertyID: entryLikeness.id)
        let picture = try await loadedPicture(model)
        #expect(picture.useCitationRegion())
        #expect(
            model.entry.draft.value?.values.valueFields.depictionDraft.locator.region
                == entryLikenessRegion.boundingRectangle
        )
        model.cancelSheet()

        // A Citation with no region of its own offers none.
        await select("cit-5", onArtifact: "art-1", in: model)
        model.entry.open(.add(subjectID: personID))
        model.entry.choose(propertyID: entryLikeness.id)
        let plain = try await loadedPicture(model)
        #expect(!plain.useCitationRegion())
    }
}
