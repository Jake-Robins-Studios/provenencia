import SwiftUI

/// What a page draws in place of its content when a shared list it is built from has not loaded
/// (`WorkspaceSession/unloadedSharedLists(among:)`): the Empty state naming the lists, and nothing
/// more. The workspace has already reported the failure once, in a toast; reading the list again is
/// opening the page again, so there is no button. A list page places it where its failure callout
/// stood (`pvListPageMessage()`); the graph and Promote stretch it over their body.
struct SharedListNotLoadedState: View {
    let lists: [WorkspaceSharedList]

    var body: some View {
        PVEmptyState(
            icon: .library,
            verbatimTitle: L10n.Workspace.sharedListNotLoadedTitle(count: lists.count),
            message: L10n.Workspace.sharedListNotLoadedMessage(WorkspaceSharedList.names(lists), count: lists.count)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("sharedList.notLoaded")
    }
}

#if DEBUG
#Preview("One list") {
    SharedListNotLoadedState(lists: [.properties])
        .padding(PVSpacing.space9)
        .background(PVColor.surfacePage)
}

#Preview("Two lists") {
    SharedListNotLoadedState(lists: [.sourceTypes, .metadataFields])
        .padding(PVSpacing.space9)
        .background(PVColor.surfacePage)
}
#endif
