import AppKit
import Foundation
import Observation
import os

/// OCR and paste-transcription commands for the citation composer.
@MainActor
@Observable
final class CitationTranscriptionModel {
    private let fields: CitationFieldsDraft
    private let artifactViewer: ArtifactViewerModel
    private let ocrEngine: any OCREngine

    private(set) var isTranscribing = false
    var ocrMessage: String?
    /// How many times the researcher stopped a reading; the view speaks each one.
    private(set) var stopCount = 0
    /// The engine call: the newest start applies, a stop or a limit drops it.
    @ObservationIgnored private let recognition = LatestCall()
    /// Ends the reading at `WorkspaceLeaveCheck.waitLimit`.
    @ObservationIgnored private let limit: LatestCall
    private var lastPastePage: Int?
    private var lastPasteText = ""
    private var isApplyingPaste = false

    init(
        fields: CitationFieldsDraft,
        artifactViewer: ArtifactViewerModel,
        ocrEngine: any OCREngine,
        sleep: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.fields = fields
        self.artifactViewer = artifactViewer
        self.ocrEngine = ocrEngine
        self.limit = LatestCall(sleep: sleep)
    }

    /// Image raster only — PDF Artifacts use a live `PDFDocument`, not `displayImage`.
    var imageRaster: NSImage? {
        guard artifactViewer.kind == .image else { return nil }
        return artifactViewer.displayImage
    }

    var canAutoTranscribe: Bool {
        artifactViewer.kind == .image && artifactViewer.displayRaster != nil && !isTranscribing
    }

    var canPasteTranscription: Bool {
        artifactViewer.kind == .pdf
            && artifactViewer.findHasTextLayer
            && artifactViewer.hasUserSelection
    }

    var needsWholePageWarning: Bool {
        guard let image = imageRaster, fields.locator.region == nil else { return false }
        return OCRImage.isOversized(image.size)
    }

    var actionHint: String {
        if artifactViewer.kind == .pdf {
            return pasteHint
        }
        return autoTranscribeHint
    }

    var autoTranscribeHint: String {
        switch artifactViewer.kind {
        case .pdf:
            return pasteHint
        case .audio:
            return L10n.string(L10n.CitationComposer.autoTranscribeHintAudio)
        case .video:
            return L10n.string(L10n.CitationComposer.autoTranscribeHintVideo)
        case .unsupported:
            return L10n.string(L10n.CitationComposer.autoTranscribeHintNoRaster)
        case .image:
            break
        }
        if imageRaster == nil {
            return artifactViewer.emptyReason == .missingFile
                ? L10n.string(L10n.CitationComposer.autoTranscribeHintMissingFile)
                : L10n.string(L10n.CitationComposer.autoTranscribeHintNoRaster)
        }
        if fields.locator.hasRegion {
            return L10n.string(L10n.CitationComposer.autoTranscribeHintRegion)
        }
        return L10n.string(L10n.CitationComposer.autoTranscribeHintWholeImage)
    }

    private var pasteHint: String {
        if !artifactViewer.findHasTextLayer {
            return L10n.string(L10n.CitationComposer.pasteHintNoTextLayer)
        }
        if let page = lastPastePage, artifactViewer.userSelectionText == lastPasteText {
            return L10n.CitationComposer.pasteHintAfter(page: page)
        }
        if artifactViewer.hasUserSelection, let page = artifactViewer.userSelectionPage {
            return L10n.CitationComposer.pasteHintSelected(
                lines: artifactViewer.userSelectionLineCount,
                page: page
            )
        }
        return L10n.string(L10n.CitationComposer.pasteHintSelect)
    }

    func noteUserEditedTranscription() {
        guard !isApplyingPaste else { return }
        ocrMessage = nil
        lastPastePage = nil
        lastPasteText = ""
    }

    /// Returns a confirm payload when replacing text or warning about whole-page OCR.
    func autoTranscribeConfirmIfNeeded() -> CitationComposerModel.PendingTranscriptionConfirm? {
        guard canAutoTranscribe else { return nil }
        ocrMessage = nil
        let hasText = !fields.transcription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let wholePage = needsWholePageWarning
        if hasText || wholePage {
            return CitationComposerModel.PendingTranscriptionConfirm(
                existingText: fields.transcription,
                includeWholePage: wholePage
            )
        }
        return nil
    }

    func pasteConfirmIfNeeded() -> CitationComposerModel.PendingTranscriptionConfirm? {
        guard canPasteTranscription else { return nil }
        let hasText = !fields.transcription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard hasText else { return nil }
        return CitationComposerModel.PendingTranscriptionConfirm(
            existingText: fields.transcription,
            includeWholePage: false,
            pastePage: artifactViewer.userSelectionPage,
            pasteLineCount: artifactViewer.userSelectionLineCount
        )
    }

    func applyPasteTranscription() {
        guard canPasteTranscription else { return }
        let text = artifactViewer.userSelectionText
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isApplyingPaste = true
        lastPastePage = artifactViewer.userSelectionPage
        lastPasteText = artifactViewer.userSelectionText
        fields.transcription = text
        isApplyingPaste = false
        ocrMessage = nil
    }

    func dismissOCRMessage() {
        ocrMessage = nil
    }

    /// Starts reading the image (or its region) and returns at once. The result fills the
    /// transcription unless `stopAutoTranscribe()`, the limit or `endRun(message:)` came first.
    func startAutoTranscribe() {
        guard canAutoTranscribe, let cgImage = artifactViewer.displayRaster else { return }
        let source: CGImage
        if let region = fields.locator.region, region.isValid {
            guard let cropped = ArtifactRegionCrop.boundingBox(of: cgImage, region: region) else {
                Self.log.error(
                    "Auto Transcribe: region crop failed on \(Self.describe(cgImage), privacy: .public)"
                )
                ocrMessage = L10n.string(L10n.CitationComposer.autoTranscribeFailed)
                return
            }
            source = cropped
        } else {
            source = cgImage
        }
        fields.clearSaveFailure()
        isTranscribing = true
        let engine = ocrEngine
        let imageSummary = Self.describe(source)
        recognition.start({
            try await engine.recognizeText(in: source)
        }, apply: { [weak self] result in
            if case .failure(let error) = result {
                let reason = String(describing: error)
                Self.log.error(
                    "Auto Transcribe: Vision failed on \(imageSummary, privacy: .public): \(reason, privacy: .public)"
                )
            }
            self?.applyRecognition(result)
        })
        limit.fire(after: WorkspaceLeaveCheck.waitLimit) { [weak self] in
            Self.log.error("Auto Transcribe: time limit reached on \(imageSummary, privacy: .public)")
            self?.endRun(message: L10n.string(L10n.CitationComposer.autoTranscribeFailed))
        }
    }

    /// The researcher stopped the reading: nothing is written and no callout shows.
    func stopAutoTranscribe() {
        guard isTranscribing else { return }
        endRun(message: nil)
        stopCount += 1
    }

    /// The one end of a reading: the engine call and the limit are dropped, and `message` shows.
    func endRun(message: String?) {
        recognition.cancel()
        limit.cancel()
        isTranscribing = false
        ocrMessage = message
    }

    /// Returns once the reading has finished or been dropped. Tests await it.
    func awaitAutoTranscribe() async {
        await recognition.settle()
    }

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Provenencia",
        category: "AutoTranscribe"
    )

    /// The image's shape and pixel format, for the log: never its content.
    private static func describe(_ image: CGImage) -> String {
        let space = image.colorSpace?.name.map { $0 as String } ?? "no color space"
        return "\(image.width)x\(image.height), \(image.bitsPerComponent) bpc, "
            + "\(image.bitsPerPixel) bpp, \(space), alpha \(image.alphaInfo.rawValue), "
            + "bitmapInfo \(image.bitmapInfo.rawValue)"
    }

    private func applyRecognition(_ result: Result<String, Error>) {
        switch result {
        case .success(let recognized):
            let text = recognized.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty {
                endRun(message: L10n.string(L10n.CitationComposer.autoTranscribeNothingFound))
                return
            }
            fields.transcription = text
            endRun(message: nil)
        case .failure:
            endRun(message: L10n.string(L10n.CitationComposer.autoTranscribeFailed))
        }
    }
}
