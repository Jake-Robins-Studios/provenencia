import CoreGraphics
import Foundation
import Vision

/// Recognized lines as one paragraph. Breaks become single spaces.
enum OCRTranscription {
    static func flowing(_ lines: [String]) -> String {
        lines
            .joined(separator: "\n")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}

/// Vision adapter. Tests inject a fake ``OCREngine``; `VisionOCREngineTests` constructs this only to cancel it before it reads.
struct VisionOCREngine: OCREngine {
    func recognizeText(in image: CGImage) async throws -> String {
        let cancel = RecognitionCancel()
        let work = Task.detached {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            guard cancel.begin(request) else { throw CancellationError() }
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                if cancel.isCancelled { throw CancellationError() }
                throw error
            }
            if cancel.isCancelled { throw CancellationError() }
            let lines = (request.results ?? []).compactMap { observation in
                observation.topCandidates(1).first?.string
            }
            return OCRTranscription.flowing(lines)
        }
        return try await withTaskCancellationHandler(
            operation: { try await work.value },
            onCancel: {
                cancel.cancel()
                work.cancel()
            }
        )
    }
}

/// What a cancel reaches: the running request and whether a cancel came first, kept under a lock
/// because the cancel arrives from another thread than the one reading.
private final class RecognitionCancel: @unchecked Sendable {
    private let lock = NSLock()
    private var request: VNRequest?
    private var cancelled = false

    var isCancelled: Bool {
        lock.withLock { cancelled }
    }

    /// Holds `request` so a later cancel reaches it. False when a cancel already came.
    func begin(_ request: VNRequest) -> Bool {
        lock.withLock {
            if cancelled { return false }
            self.request = request
            return true
        }
    }

    func cancel() {
        let held = lock.withLock {
            cancelled = true
            return request
        }
        held?.cancel()
    }
}
