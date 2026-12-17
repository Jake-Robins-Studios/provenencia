import AppKit
import CoreGraphics
import Foundation
import PDFKit
import Testing
@testable import Provenencia

@Suite(.serialized, .tempFolders)
@MainActor
struct CitationAutoTranscribeTests {
    private let sourceID = "src-1"
    private let graphID = "g-1"
    private let subjectID = "sub-person-1"
    private let personTypeID = "type-person"
    private let eventTypeID = "type-event"
    private let placeTypeID = "type-place"
    private let namePropertyID = "prop-name"

    @Test func pdfArtifactDoesNotSendToOCR() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "application/pdf", relPath: "objects/file-0.pdf")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(!model.canAutoTranscribe)
        #expect(model.isPDFArtifact)
        model.requestAutoTranscribe()
        #expect(engine.recognizeCount == 0)
        #expect(!model.canPasteTranscription)
        #expect(
            model.transcriptionActionHint
                == L10n.string(L10n.CitationComposer.pasteHintSelect)
        )
    }

    @Test func pasteFillsTranscriptionFromSelection() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "application/pdf", relPath: "objects/file-0.pdf")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.artifactViewer.installUserSelectionForTesting(
            text: "Margt. Alderwick\nThos. do.",
            page: 3
        )
        #expect(model.canPasteTranscription)
        #expect(!model.fields.isDirty)
        model.requestPasteTranscription()
        #expect(model.transcription == "Margt. Alderwick\nThos. do.")
        #expect(model.fields.isDirty)
        #expect(model.unsavedEntry.state() == .dirty)
        #expect(model.artifactViewer.userSelectionText.contains("Margt."))
        #expect(model.artifactViewer.userSelectionPage == 3)
        #expect(engine.recognizeCount == 0)
        #expect(
            model.transcriptionActionHint
                == L10n.CitationComposer.pasteHintAfter(page: 3)
        )
    }

    @Test func emptySelectionDoesNotPaste() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "application/pdf", relPath: "objects/file-0.pdf")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.artifactViewer.installUserSelectionForTesting(text: "   \n  ", page: 1)
        #expect(!model.canPasteTranscription)
        model.transcription = "kept"
        model.fields.captureBaseline()
        model.requestPasteTranscription()
        #expect(model.transcription == "kept")
        #expect(model.pendingTranscriptionConfirm == nil)
        #expect(engine.recognizeCount == 0)
    }

    @Test func pasteReplaceDoesNotOverwriteWithoutConfirm() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "application/pdf", relPath: "objects/file-0.pdf")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcription = "existing"
        model.artifactViewer.installUserSelectionForTesting(text: "new line", page: 2)
        model.requestPasteTranscription()
        #expect(model.transcription == "existing")
        #expect(model.pendingTranscriptionConfirm?.isPaste == true)
        #expect(model.pendingTranscriptionConfirm?.pastePage == 2)
        #expect(model.pendingTranscriptionConfirm?.pasteLineCount == 1)
        model.pendingTranscriptionConfirm = nil
        #expect(model.transcription == "existing")
        model.confirmPasteTranscription()
        #expect(model.transcription == "new line")
        #expect(engine.recognizeCount == 0)
    }

    @Test func scannedPDFDisablesPaste() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writeBlankPDF(projectDir: projectDir, relPath: "objects/scan.pdf", pageCount: 2)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "application/pdf", relPath: "objects/scan.pdf")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(model.isPDFArtifact)
        await model.artifactViewer.settleTextLayer()
        #expect(!model.artifactViewer.findHasTextLayer)
        model.artifactViewer.installUserSelectionForTesting(text: "ghost", page: 1)
        #expect(!model.canPasteTranscription)
        model.requestPasteTranscription()
        #expect(model.transcription.isEmpty)
        #expect(
            model.transcriptionActionHint
                == L10n.string(L10n.CitationComposer.pasteHintNoTextLayer)
        )
        #expect(engine.recognizeCount == 0)
    }

    @Test func imageArtifactDoesNotPaste() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.artifactViewer.installUserSelectionForTesting(text: "should not paste", page: 1)
        #expect(model.canAutoTranscribe)
        #expect(!model.canPasteTranscription)
        model.requestPasteTranscription()
        #expect(model.transcription.isEmpty)
        #expect(engine.recognizeCount == 0)
    }

    @Test func missingImageFileDisablesButton() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/missing.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(model.isImageArtifact)
        #expect(model.imageRaster == nil)
        #expect(!model.canAutoTranscribe)
        model.requestAutoTranscribe()
        #expect(engine.recognizeCount == 0)
        #expect(
            model.autoTranscribeHint
                == L10n.string(L10n.CitationComposer.autoTranscribeHintMissingFile)
        )
    }

    @Test func audioArtifactDisablesButton() async {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        ArtifactFileFixtures.seedArtifact(store, mediaType: "audio/mpeg", relPath: "objects/file-0.mp3")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(!model.canAutoTranscribe)
        model.requestAutoTranscribe()
        #expect(engine.recognizeCount == 0)
        #expect(
            model.autoTranscribeHint
                == L10n.string(L10n.CitationComposer.autoTranscribeHintAudio)
        )
    }

    @Test func fillWritesTranscriptionAndDirtiesFields() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.result = .success("Alderwick")
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(model.canAutoTranscribe)
        #expect(!model.fields.isDirty)
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(model.transcription == "Alderwick")
        #expect(model.fields.isDirty)
        #expect(model.unsavedEntry.state() == .dirty)
        #expect(model.transcriptionOCRMessage == nil)
        #expect(!model.transcriptionUncertain)
        #expect(engine.recognizeCount == 1)
    }

    @Test func emptyResultKeepsPriorText() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.result = .success("   ")
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcription = "kept"
        model.fields.captureBaseline()
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(model.transcription == "kept")
        #expect(
            model.transcriptionOCRMessage
                == L10n.string(L10n.CitationComposer.autoTranscribeNothingFound)
        )
    }

    @Test func failureKeepsPriorText() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.result = .failure(TestOCRError.failed)
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcription = "kept"
        model.fields.captureBaseline()
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(model.transcription == "kept")
        #expect(
            model.transcriptionOCRMessage
                == L10n.string(L10n.CitationComposer.autoTranscribeFailed)
        )
    }

    @Test func replaceDoesNotOverwriteWithoutConfirm() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.result = .success("new")
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcription = "existing"
        model.requestAutoTranscribe()
        #expect(engine.recognizeCount == 0)
        #expect(model.transcription == "existing")
        #expect(model.pendingTranscriptionConfirm?.existingText == "existing")
        #expect(model.pendingTranscriptionConfirm?.includeWholePage == false)
        model.pendingTranscriptionConfirm = nil
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(model.transcription == "new")
    }

    @Test func wholePageWarnsOnlyWhenOversizedAndNoRegion() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(!model.needsWholePageWarning)
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(engine.recognizeCount == 1)

        model.artifactViewer.installImageForTesting(
            NSImage(size: NSSize(width: 6200, height: 8400)),
            raster: ArtifactRegionCrop.cgImage(from: try ArtifactFileFixtures.blankImage(width: 1, height: 1))
        )
        engine.resetCount()
        model.requestAutoTranscribe()
        #expect(model.needsWholePageWarning)
        #expect(model.pendingTranscriptionConfirm?.includeWholePage == true)
        #expect(engine.recognizeCount == 0)

        let points = ArtifactRegionGeometry.rectanglePoints(
            from: CGPoint(x: 0.1, y: 0.1),
            to: CGPoint(x: 0.4, y: 0.4)
        )
        model.artifactViewer.installImageForTesting(
            try ArtifactFileFixtures.blankImage(width: 8, height: 8)
        )
        #expect(model.setRegion(ArtifactRegionDraft(kind: .rectangle, points: points)))
        model.transcription = ""
        model.pendingTranscriptionConfirm = nil
        #expect(!model.needsWholePageWarning)
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(engine.recognizeCount == 1)
    }

    @Test func regionCropIsSmallerThanFullImage() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        let raster = try ArtifactFileFixtures.blankImage(width: 8, height: 8)
        model.artifactViewer.installImageForTesting(raster)
        let points = ArtifactRegionGeometry.rectanglePoints(
            from: CGPoint(x: 0.25, y: 0.25),
            to: CGPoint(x: 0.75, y: 0.75)
        )
        #expect(model.setRegion(ArtifactRegionDraft(kind: .rectangle, points: points)))
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(engine.lastSize == CGSize(width: 4, height: 4))
    }

    @Test func autoTranscribeUsesTheDecodedRaster() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writeImage(
            projectDir: projectDir, relPath: "objects/ab/cd/big.png", width: 3000, height: 2000, fileType: .png
        )
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/big.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        let points = ArtifactRegionGeometry.rectanglePoints(
            from: CGPoint(x: 0, y: 0),
            to: CGPoint(x: 1, y: 0.5)
        )
        #expect(model.setRegion(ArtifactRegionDraft(kind: .rectangle, points: points)))
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(engine.lastSize == CGSize(width: 3000, height: 1000))
    }

    @Test func refusedImageCannotTranscribe() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writeDeclaredPNGHeader(
            projectDir: projectDir, relPath: "objects/ab/cd/huge.png", width: 20000, height: 20000
        )
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/huge.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        #expect(model.artifactViewer.emptyReason == .imageTooLarge)
        #expect(!model.canAutoTranscribe)
        #expect(engine.recognizeCount == 0)
    }

    @Test func disabledWhileRunningAndLocatorHeld() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.hold.isOn = true
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcriptions.startAutoTranscribe()
        #expect(!model.canAutoTranscribe)
        #expect(model.isTranscribing)
        #expect(model.unsavedEntry.state() == .saving)
        let points = ArtifactRegionGeometry.rectanglePoints(
            from: CGPoint(x: 0.1, y: 0.1),
            to: CGPoint(x: 0.2, y: 0.2)
        )
        #expect(!model.setRegion(ArtifactRegionDraft(kind: .rectangle, points: points)))
        await engine.hold.untilSuspended(1)
        engine.hold.release()
        await model.awaitAutoTranscribe()
        #expect(!model.isTranscribing)
        #expect(model.canAutoTranscribe)
    }

    /// T-5 (D-2, UX-1): a failed save from earlier does not drop a leave that waited only on Auto Transcribe.
    @Test func aStaleSaveFailureDoesNotDropALeaveThatWaitedOnTranscribe() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        let artifactID = model.selectedArtifactID
        model.selectedArtifactID = nil
        model.transcription = "note"
        await model.fields.saveCitation()
        #expect(model.fields.saveFailed)
        model.selectedArtifactID = artifactID
        model.transcription = "dirty again"

        let check = WorkspaceLeaveCheck.testing()
        check.work.add(.asked(model.unsavedEntry))
        engine.hold.isOn = true
        model.transcriptions.startAutoTranscribe()
        var steps = 0
        #expect(check.hold(.back, step: { steps += 1 }))
        await engine.hold.untilSuspended(1)
        engine.hold.release()
        await model.awaitAutoTranscribe()
        #expect(await waitUntil { check.ask != nil })
        #expect(steps == 0)
    }

    /// An image Citation model whose engine holds each reading, with "Margt." typed in.
    private func heldModel(
        engine: FakeOCREngine,
        sleep: @escaping @MainActor (Duration) async -> Void = ManualSleep().sleep
    ) async throws -> CitationComposerModel {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        engine.hold.isOn = true
        let model = makeModel(store: store, projectDir: projectDir, engine: engine, sleep: sleep)
        await model.prepare()
        model.transcription = "Margt."
        return model
    }

    private func settleWrites() async {
        for _ in 0..<50 { await Task.yield() }
    }

    /// T-1 (AC-1.1, AC-1.2, D-8).
    @Test func stopEndsTheRunAndWritesNothing() async throws {
        let engine = FakeOCREngine()
        engine.result = .success("Thos. Hale")
        let model = try await heldModel(engine: engine)
        model.transcriptions.startAutoTranscribe()
        #expect(model.isTranscribing)
        await engine.hold.untilSuspended(1)
        model.stopAutoTranscribe()
        #expect(!model.isTranscribing)
        #expect(model.unsavedEntry.state() != .saving)
        #expect(model.transcriptionOCRMessage == nil)
        #expect(model.transcriptions.stopCount == 1)
        #expect(model.canAutoTranscribe)
        engine.hold.release()
        await settleWrites()
        #expect(model.transcription == "Margt.")
    }

    /// T-2 (AC-2.1, D-1).
    @Test func theLimitEndsTheRunWithTheFailure() async throws {
        let engine = FakeOCREngine()
        engine.result = .success("Thos. Hale")
        let sleep = ManualSleep()
        let model = try await heldModel(engine: engine, sleep: sleep.sleep)
        model.transcriptions.startAutoTranscribe()
        await sleep.settle()
        await engine.hold.untilSuspended(1)
        await sleep.fire(0)
        #expect(!model.isTranscribing)
        #expect(model.transcriptionOCRMessage == L10n.string(L10n.CitationComposer.autoTranscribeFailed))
        #expect(model.transcription == "Margt.")
        engine.hold.release()
        await settleWrites()
        #expect(model.transcription == "Margt.")
    }

    /// T-3 (AC-2.4).
    @Test func aResultEndsTheLimit() async throws {
        let engine = FakeOCREngine()
        engine.result = .success("recognized")
        let sleep = ManualSleep()
        let model = try await heldModel(engine: engine, sleep: sleep.sleep)
        model.transcriptions.startAutoTranscribe()
        await sleep.settle()
        await engine.hold.untilSuspended(1)
        engine.hold.release()
        await model.awaitAutoTranscribe()
        #expect(model.transcription == "recognized")
        await sleep.fire(0)
        #expect(model.transcriptionOCRMessage == nil)
        #expect(!model.isTranscribing)
    }

    /// T-4 (AC-1.4).
    @Test func startingAgainAfterStopReadsAgain() async throws {
        let engine = FakeOCREngine()
        engine.result = .success("first")
        let model = try await heldModel(engine: engine)
        model.transcriptions.startAutoTranscribe()
        await engine.hold.untilSuspended(1)
        model.stopAutoTranscribe()
        engine.result = .success("second")
        model.transcriptions.startAutoTranscribe()
        await engine.hold.untilSuspended(2)
        engine.hold.release()
        engine.hold.release()
        await model.awaitAutoTranscribe()
        await settleWrites()
        #expect(model.transcription == "second")
        #expect(engine.recognizeCount == 2)
    }

    /// T-5 (AC-1.3, AC-2.2, D-5): Cancel drops a waiting leave; the limit lets it go.
    @Test(arguments: [true, false])
    func stopDropsAWaitingLeaveTheLimitLetsItGo(stops: Bool) async throws {
        let engine = FakeOCREngine()
        let runSleep = ManualSleep()
        let checkSleep = ManualSleep()
        let model = try await heldModel(engine: engine, sleep: runSleep.sleep)
        model.fields.captureBaseline()
        let check = WorkspaceLeaveCheck.testing(sleep: checkSleep.sleep)
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: UUID().uuidString, leaveCheck: check)
        model.navigation = navigation
        check.work.add(.asked(model.unsavedEntry))
        model.transcriptions.startAutoTranscribe()
        await runSleep.settle()
        await engine.hold.untilSuspended(1)
        var steps = 0
        #expect(check.hold(.back, step: { steps += 1 }))
        await checkSleep.settle()
        if stops {
            model.stopAutoTranscribe()
            #expect(!check.isHolding)
            #expect(steps == 0)
        } else {
            await runSleep.fire(0)
            #expect(await waitUntil { steps == 1 })
            #expect(!check.isHolding)
        }
        engine.hold.release()
        await settleWrites()
        if stops {
            #expect(steps == 0)
            // Nothing is held and nothing unsaved: `hold` is false and the caller runs the step.
            let held = check.hold(.back, step: { steps += 1 })
            #expect(!held)
            if !held { steps += 1 }
            #expect(steps == 1)
        } else {
            #expect(steps == 1)
        }
    }

    /// T-6 (D-6): a page that goes away stops its reading without a word.
    @Test func stopPageWorkEndsTheRun() async throws {
        let engine = FakeOCREngine()
        engine.result = .success("Thos. Hale")
        let model = try await heldModel(engine: engine)
        model.transcriptions.startAutoTranscribe()
        await engine.hold.untilSuspended(1)
        model.stopPageWork()
        #expect(!model.isTranscribing)
        #expect(model.transcriptions.stopCount == 0)
        engine.hold.release()
        await settleWrites()
        #expect(model.transcription == "Margt.")
    }

    @Test func editingFieldClearsCallout() async throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        let store = makeStore(projectDir: projectDir)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/ab/cd/sample.png")
        ArtifactFileFixtures.seedArtifact(store, mediaType: "image/png", relPath: "objects/ab/cd/sample.png")
        let engine = FakeOCREngine()
        engine.result = .failure(TestOCRError.failed)
        let model = makeModel(store: store, projectDir: projectDir, engine: engine)
        await model.prepare()
        model.transcriptions.startAutoTranscribe()
        await model.awaitAutoTranscribe()
        #expect(model.transcriptionOCRMessage != nil)
        model.transcription = "typed"
        #expect(model.transcriptionOCRMessage == nil)
    }

    private func makeStore(projectDir: String) -> FakeStore {
        let store = FakeStore()
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: personTypeID, key: "person", origin: "provenencia", label: "Person",
                description: "", refPrefix: "PER", candidateRefPrefix: "CPER"
            ),
            CatalogSubjectType(
                id: eventTypeID, key: "event", origin: "provenencia", label: "Event",
                description: "", refPrefix: "EVT", candidateRefPrefix: "CEVT"
            ),
            CatalogSubjectType(
                id: placeTypeID, key: "place", origin: "provenencia", label: "Place",
                description: "", refPrefix: "PLC", candidateRefPrefix: "CPLC"
            ),
        ]
        store.propertiesByProject[projectDir] = [
            CatalogProperty(
                id: namePropertyID, key: "name", origin: "provenencia", label: "Name",
                description: "", valueType: "name"
            ),
        ]
        store.subjectTypePropertiesByType[personTypeID] = [
            CatalogSubjectTypeProperty(
                property: store.propertiesByProject[projectDir]![0],
                sortOrder: 0,
                locked: false
            ),
        ]
        store.connectRules = CatalogConnectRule.productMatrix
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID, ref: "SRC-1", sourceTypeID: "stype", title: "Census", description: ""
            ),
        ]
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: ["art-0"]
            ),
        ]
        store.subjectsByGraph[graphID] = [
            CatalogSubject(
                id: subjectID, ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID,
                label: "Margt.", description: ""
            ),
        ]
        store.subjectPositionsBySubject[subjectID] = CatalogSubjectPosition(
            subjectID: subjectID, gridX: 0, gridY: 0
        )
        return store
    }

    private func makeModel(
        store: FakeStore,
        projectDir: String,
        engine: FakeOCREngine,
        sleep: @escaping @MainActor (Duration) async -> Void = ManualSleep().sleep
    ) -> CitationComposerModel {
        CitationComposerModel(
            sourceID: sourceID,
            graphID: graphID,
            opening: WorkspaceLocation.evidenceGraph(sourceId: sourceID, graphId: graphID)
                .showingComposer(citationID: nil, artifactID: "art-0"),
            session: WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store),
            store: store,
            userID: "user-1",
            ocrEngine: engine,
            sleep: sleep
        )
    }
}

private enum TestOCRError: Error {
    case failed
}

private final class FakeOCREngine: OCREngine, @unchecked Sendable {
    private let lock = NSLock()
    var result: Result<String, Error> = .success("recognized")
    let hold = FakeHold()
    private(set) var lastSize: CGSize?
    private(set) var recognizeCount = 0

    func recognizeText(in image: CGImage) async throws -> String {
        let result = lock.withLock {
            recognizeCount += 1
            lastSize = CGSize(width: image.width, height: image.height)
            return self.result
        }
        await hold.wait()
        return try result.get()
    }

    func resetCount() {
        lock.lock()
        recognizeCount = 0
        lock.unlock()
    }
}
