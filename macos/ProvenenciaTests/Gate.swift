import Foundation

/// One-shot gate a test opens to let work it started finish: any number of tasks `wait()`, and
/// `open()` lets them all through, now and later. Tests share this one; do not write another copy.
@MainActor
final class Gate {
    private var continuations: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false

    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { continuation in
            if isOpen {
                continuation.resume()
            } else {
                continuations.append(continuation)
            }
        }
    }

    func open() {
        isOpen = true
        for continuation in continuations {
            continuation.resume()
        }
        continuations.removeAll()
    }
}
