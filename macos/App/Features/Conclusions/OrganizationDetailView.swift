import SwiftUI

/// The Organization page (S17-08, board S17-D4). A configuration of `ConclusionDetailPage`: its
/// names and type, the type again under the title, and no gallery.
struct OrganizationDetailView: View {
    let session: WorkspaceSession
    let entityId: String
    let userID: String

    var body: some View {
        ConclusionDetailPage(
            session: session,
            entityId: entityId,
            pageIdentifier: "organizations.detail",
            errorIdentifier: "organizations.detail.error",
            userID: userID,
            make: { detail, _ in OrganizationDetailContent(detail: detail) },
            secondary: { ConclusionDetailTextLine(text: $0.type, recorded: $0.typeIsRecorded) }
        )
    }
}
