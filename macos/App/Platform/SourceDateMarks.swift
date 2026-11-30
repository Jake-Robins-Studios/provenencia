import Foundation

/// The rules a Source date's two marks (Published date unknown, Date from outside the source) follow in a
/// draft, shared by the Source date dialog and the Add and Copy Source sheets. The draft holds the ticked
/// mark and sends it; the engine settles it against the date (`valuemark.Settle`).
enum SourceDateMarks {
    /// The date a save sends: none under Unknown, else the form's date (nil while blank).
    static func sentDate(_ date: DateValueDraft, mark: CatalogValueMark?) -> CatalogDateValueInput? {
        formIsOff(mark) ? nil : date.value
    }

    /// Supplied is ticked and the form is still blank: the dialog cannot save until a date is entered.
    static func waitsForDate(_ date: DateValueDraft, mark: CatalogValueMark?) -> Bool {
        mark == .supplied && date.isBlank
    }

    /// Unknown: the form and the second box are disabled, and the date is neither sent nor validated. What was
    /// typed stays in the form.
    static func formIsOff(_ mark: CatalogValueMark?) -> Bool {
        mark == .unknown
    }

    /// Clear date: the date empties and both boxes untick.
    static func clear(date: inout DateValueDraft, mark: inout CatalogValueMark?) {
        date = .empty()
        mark = nil
    }

    /// What ticking (`on`) or unticking a box makes the mark: the box's own mark, or none.
    static func ticked(_ box: CatalogValueMark, on: Bool) -> CatalogValueMark? {
        on ? box : nil
    }
}
