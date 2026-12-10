import Foundation

/// What a sheet's save answers: it failed (the sheet stays open with its error), it saved and
/// returns the row, or it saved and its reply was lost (`CatalogSavedWithoutRow`), so the sheet
/// closes with no row to use. A sheet's `onSave` reads it in one `switch`.
enum CatalogSheetSave<Row> {
    case failed
    case saved(Row)
    case savedWithoutRow

    /// The step a sheet's `onSave` answers: nil keeps the sheet open on a failure, an empty step
    /// closes it when the save lost its reply, and `then(row)` runs once it has gone for a row.
    @MainActor
    func onSave(_ then: @escaping @MainActor (Row) -> Void) -> (@MainActor () -> Void)? {
        switch self {
        case .failed: return nil
        case .savedWithoutRow: return {}
        case .saved(let row): return { then(row) }
        }
    }
}
