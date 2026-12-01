import SwiftUI

/// Brings a view into the enclosing scroll view and, when it has a field, focuses it, each time
/// `request` changes. Keep editing on an unsaved-work confirm shows the editor this way.
private struct PVShowsOnRequest: ViewModifier {
    let request: Int
    let focus: PVFieldFocus?
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .id(id)
            .pvScrollsRowIntoView(id, whenRequested: request)
            .onChange(of: request) {
                if let focus { FocusClaim.claim(focus) }
            }
    }
}

extension View {
    /// Scrolls this view into view, and takes keyboard focus through `focus`, whenever `request`
    /// changes. Pass the same `PVFieldFocus` the field was given; with none, only the scroll runs.
    /// A view in a pinned header, outside the scroll content, finds nothing to scroll and still
    /// takes focus.
    func pvShowsOnRequest(_ request: Int, focus: PVFieldFocus? = nil) -> some View {
        modifier(PVShowsOnRequest(request: request, focus: focus))
    }
}
