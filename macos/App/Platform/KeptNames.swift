import Foundation

/// The kept names of a record titled by them (a Place's toponyms, an Organization's names): the
/// one rule for which name a row shows and how many more it has. Go orders the names and chooses
/// the title source; this reads them. Not a view.
enum KeptNames {
    /// The first kept name with text, trimmed.
    static func first(_ names: [String]) -> String? {
        names.map(trimmed).first { !$0.isEmpty }
    }

    /// Kept names beyond the one shown, for a later +N.
    static func extraCount(_ names: [String]) -> Int {
        max(0, names.map(trimmed).filter { !$0.isEmpty }.count - 1)
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
