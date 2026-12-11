import SwiftUI

/// The one map from a primary kind to its list type and its record page. Swift needs a static type
/// for each, so each is an exhaustive `switch`: a new `EvidencePrimaryKind` case does not compile
/// until it names its list and its page here. The kind's other facts are its descriptor's.
extension EvidencePrimaryKind {
    /// The list type of the kind: its rows, key and row location.
    var listKind: any ConclusionListKind.Type {
        switch self {
        case .person: PersonsList.self
        case .event: EventsList.self
        case .place: PlacesList.self
        case .organization: OrganizationsList.self
        }
    }

    /// The kind's list page.
    @MainActor
    func listPage(session: WorkspaceSession) -> AnyView {
        Self.page(listKind, session: session)
    }

    /// The kind's record page for `entityId`.
    @MainActor @ViewBuilder
    func detailPage(session: WorkspaceSession, entityId: String, userID: String) -> some View {
        switch self {
        case .person: PersonDetailView(session: session, entityId: entityId, userID: userID)
        case .event: EventDetailView(session: session, entityId: entityId, userID: userID)
        case .place: PlaceDetailView(session: session, entityId: entityId, userID: userID)
        case .organization: OrganizationDetailView(session: session, entityId: entityId, userID: userID)
        }
    }

    @MainActor
    private static func page<List: ConclusionListKind>(_: List.Type, session: WorkspaceSession) -> AnyView {
        AnyView(ConclusionListPage<List>(session: session))
    }
}
