import SwiftUI

/// The S9-D2 row anatomy for a Conclusion list, supplying `PVList`'s slots.
/// Shared by every Conclusion list. The secondary line is per kind: birth and
/// death for Persons, the date and place for Events, the parent chain for
/// Places, the type for Organizations.
///
/// - **thumbnail:** always reserved; the kind's `subject_*` mark, or the picture a kind leads with.
/// - **title:** auto-reconciled value → *italic* working label → mono ref.
/// - **meta:** the ref, always shown — even when it is also the title — so the
///   column scans.
/// - No *mixed* marker in rows (S9-D2 decision): a mixed value shows its
///   top-ranked value; disagreement is surfaced on the detail page.
enum ConclusionListRow {
    static func thumbnail(mark: PVMarkKey) -> PVThumbnail.Content {
        PVThumbnail.Content(glyph: .mark(mark), label: nil)
    }

    static func accessibilityLabel(_ source: PVTitleSource, ref: String) -> String {
        L10n.Workspace.personRowAccessibility(title: source.spokenText, ref: ref)
    }
}

/// A Conclusion list row's second line: one line of text, italic or not, omitted when empty so
/// `PVList` lays out no second line.
struct ConclusionListTextLine: View {
    let text: String
    let italic: Bool

    var body: some View {
        if !text.isEmpty {
            Text(verbatim: text)
                .italic(italic)
                .lineLimit(1)
        }
    }
}
