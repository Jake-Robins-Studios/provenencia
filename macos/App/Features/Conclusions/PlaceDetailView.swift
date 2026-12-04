import SwiftUI

/// The Place page (S9-27 / S9-40, board S9-D7). A configuration of
/// `ConclusionDetailPage`: names, period, parent chain, and
/// Part of / Contains / Succession relationship rows.
struct PlaceDetailView: View {
    let session: WorkspaceSession
    let entityId: String
    let userID: String

    var body: some View {
        ConclusionDetailPage(
            session: session,
            entityId: entityId,
            pageIdentifier: "places.detail",
            errorIdentifier: "places.detail.error",
            userID: userID,
            make: { detail, _ in PlaceDetailContent(detail: detail) },
            secondary: { ConclusionDetailTextLine(text: $0.chain, recorded: $0.chainIsRecorded) }
        )
    }
}
