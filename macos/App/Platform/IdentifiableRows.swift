import Foundation

extension Array where Element: Identifiable & Equatable, Element.ID == String {
    /// Puts `row` into the list: replaces the row with its id, else appends it (or, when
    /// `appends` is false, adds nothing). Returns false and changes nothing for a row equal to
    /// the one held, or for a missing row that is not appended. The one "changed" rule of every
    /// cache patch of a list.
    @discardableResult
    mutating func upsert(_ row: Element, appends: Bool = true) -> Bool {
        if let index = firstIndex(where: { $0.id == row.id }) {
            guard self[index] != row else { return false }
            self[index] = row
            return true
        }
        guard appends else { return false }
        append(row)
        return true
    }

    /// Drops the rows whose ids are in `ids`. Returns false when the list held none of them.
    @discardableResult
    mutating func removeAll(ids: some Collection<String>) -> Bool {
        let before = count
        removeAll { ids.contains($0.id) }
        return count != before
    }
}
