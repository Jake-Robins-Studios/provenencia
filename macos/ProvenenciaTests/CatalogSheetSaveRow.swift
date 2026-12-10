@testable import Provenencia

extension CatalogSheetSave {
    /// The saved row, or nil for `.failed` and `.savedWithoutRow`: what a test that cares only
    /// whether a row came back reads.
    var row: Row? {
        if case .saved(let row) = self { return row }
        return nil
    }
}
