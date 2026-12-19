import Foundation

/// The vocabulary lists every page may rely on: the shared set the workspace reads as the project
/// opens (`WorkspaceSession/loadOpeningReads()`), reports once when one fails to load
/// (`WorkspaceSession/unloadedSharedLists(among:)`), and a page gates on instead of drawing a notice
/// of its own (`SharedListNotLoadedState`). A new shared list is a case here and its name.
enum WorkspaceSharedList: CaseIterable, Sendable {
    case properties
    case connectRules
    case sourceTypes
    case metadataFields
    case credibilityGrades

    /// The list's cache key in `project`.
    func key(project: ProjectKey) -> CatalogQueryKey {
        switch self {
        case .properties: .propertiesWorkspace(project: project)
        case .connectRules: .connectRules(project: project)
        case .sourceTypes: .sourceTypesList(project: project)
        case .metadataFields: .metadataFieldsList(project: project)
        case .credibilityGrades: .credibilityGradesList(project: project)
        }
    }

    /// The shared list a key reads; nil for any other key.
    init?(_ key: CatalogQueryKey) {
        guard let list = Self.allCases.first(where: { $0.key(project: key.project) == key }) else { return nil }
        self = list
    }

    /// The list as a sentence names it ("the Properties list").
    var name: LocalizedStringResource { L10n.Workspace.sharedListName(self) }

    /// `lists`' names joined as the locale's list reads, in the order given.
    static func names(_ lists: [WorkspaceSharedList]) -> String {
        L10n.list(lists.map { L10n.string($0.name) })
    }
}
