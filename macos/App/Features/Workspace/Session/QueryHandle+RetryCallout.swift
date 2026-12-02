import SwiftUI

extension PVRetryCallout {
    /// A page's or section's read-failure notice for one handle: Try again shows the handle's
    /// reading state and the notice speaks again for each new failure. `id` roots the Try again
    /// identifier (`"\(id).tryAgain"`). Callers use `readNotice`, which puts `id` on the notice.
    fileprivate init<Value>(
        title: some PVCopy,
        message: String,
        handle: QueryHandle<Value>,
        compact: Bool = false,
        id: String,
        onRetry: @escaping () -> Void
    ) {
        self.init(
            title: title,
            message: message,
            retry: L10n.Workspace.readNoticeTryAgain,
            isRetrying: handle.isReading,
            compact: compact,
            retryIdentifier: "\(id).tryAgain",
            failureRevision: handle.failureRevision,
            onRetry: onRetry
        )
    }

    /// The notice for a read that failed with nothing to show: the error's `message`, and Try again.
    static func readNotice<Value>(
        title: some PVCopy,
        message: String,
        handle: QueryHandle<Value>,
        compact: Bool = false,
        id: String,
        onRetry: @escaping () -> Void
    ) -> some View {
        PVRetryCallout(
            title: title,
            message: message,
            handle: handle,
            compact: compact,
            id: id,
            onRetry: onRetry
        )
        .accessibilityIdentifier(id)
    }

    /// The notice for a reload that failed behind data that stays on screen: the error's
    /// `refreshFailure` and the sentence that the data is from the last read, and Try again.
    static func readNotice<Value>(
        title: some PVCopy,
        refreshFailure: String,
        handle: QueryHandle<Value>,
        compact: Bool = false,
        id: String,
        onRetry: @escaping () -> Void
    ) -> some View {
        readNotice(
            title: title,
            message: L10n.Workspace.readNoticeStaleMessage(refreshFailure),
            handle: handle,
            compact: compact,
            id: id,
            onRetry: onRetry
        )
    }
}
