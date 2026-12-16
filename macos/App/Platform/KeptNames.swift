import Foundation

/// The kept names of a record titled by them (a Place's toponyms, an Organization's names): the
/// one rule for which kept name titles a record or a place line. Go orders the names and chooses
/// the title source; this reads them. Not a view.
enum KeptNames {
    /// The first kept name with text, trimmed.
    static func first(_ names: [String]) -> String? {
        names.map(trimmed).first { !$0.isEmpty }
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
