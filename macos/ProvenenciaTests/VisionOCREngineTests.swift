import CoreGraphics
import Foundation
import Testing

@testable import Provenencia

struct VisionOCREngineTests {
    private func blankImage() throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: 10, height: 10, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        return try #require(context.makeImage())
    }

    /// T-7 (D-4).
    @Test func aCancelledReadThrowsBeforeReading() async throws {
        let image = try blankImage()
        let gate = Gate()
        let task = Task {
            await gate.wait()
            return try await VisionOCREngine().recognizeText(in: image)
        }
        task.cancel()
        gate.open()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    /// A gate the test opens once the task is cancelled.
    private final class Gate: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<Void, Never>?
        private var opened = false

        func wait() async {
            await withCheckedContinuation { cont in
                let resume = lock.withLock { () -> Bool in
                    if opened { return true }
                    continuation = cont
                    return false
                }
                if resume { cont.resume() }
            }
        }

        func open() {
            let held = lock.withLock { () -> CheckedContinuation<Void, Never>? in
                opened = true
                defer { continuation = nil }
                return continuation
            }
            held?.resume()
        }
    }
}
