import Foundation

/// What a sheet's save answers: it failed (the sheet stays open with its error), it saved and
/// returns the row, or it saved and its reply was lost (`CatalogSavedWithoutRow`), so the sheet
/// closes with no row to use. A sheet's `onSave` reads it in one `switch`.
enum CatalogSheetSave<Row> {
    case failed
    case saved(Row)
    case savedWithoutRow
}
