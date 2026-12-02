import Foundation

/// What a page or a page section shows for its handle's read. A stale read stays readable while
/// it refreshes. The caller supplies its content type and the engine code that means its record
/// no longer exists; the fold does not know which page it is for.
enum ReadPresentation<Content: Equatable>: Equatable {
    case loading
    /// The record no longer exists (deleted or merged), not a failure that may pass; the page leaves.
    case gone
    case failed(String)
    /// `refreshFailure` is the message of a reload that failed behind the content, nil otherwise.
    case content(Content, refreshing: Bool, refreshFailure: String?)

    /// `gone` is the engine code the read reports for a missing record; a failure or a refresh
    /// failure with that code folds to `.gone`.
    init<Value>(
        _ reading: QueryReading<Value>,
        isFetching: Bool,
        gone: EngineErrorCode,
        content: (Value) -> Content
    ) {
        switch reading {
        case .loaded(let value, let refreshFailure):
            if let refreshFailure, Self.isGone(refreshFailure, code: gone) {
                self = .gone
            } else {
                self = .content(
                    content(value),
                    refreshing: isFetching,
                    refreshFailure: refreshFailure.map { L10n.Errors.message(for: $0) }
                )
            }
        case .failed(let error):
            if Self.isGone(error, code: gone) {
                self = .gone
            } else {
                self = .failed(L10n.Errors.message(for: error))
            }
        case .loading:
            self = .loading
        }
    }

    private static func isGone(_ error: Error, code: EngineErrorCode) -> Bool {
        (error as? CoreInvokeError)?.engineCode == code
    }
}
