@testable import Provenencia

extension CatalogSheetSave {
    /// The saved row, or nil for `.failed` and `.savedWithoutRow`: what a test that cares only
    /// whether a row came back reads.
    var row: Row? {
        if case .saved(let row) = self { return row }
        return nil
    }

    /// True only for `.failed`: a refusal or failure, where `.savedWithoutRow` also has no row.
    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }
}
