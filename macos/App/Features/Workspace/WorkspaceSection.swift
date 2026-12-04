import Foundation
import SwiftUI

/// Top-level workspace sidebar destinations (W-13, W-16).
/// Raw values match kebab-case section ids in navigation history JSON.
enum WorkspaceSection: String, Sendable, CaseIterable, Codable {
    case sources
    case sourceTypes = "source-types"
    case metadata
    case properties
    /// Conclude: one section per primary kind (`primaryKind`): its canonical handles, a list and
    /// a page for each.
    case persons
    case events
    case places
    case organizations

    /// Retired section ids still found in saved navigation history (and
    /// accepted from any caller) mapped to their current section.
    static let legacyIDs: [String: WorkspaceSection] = [
        "files": .sources, // descoped Files destination
        "source-fields": .metadata, // renamed in S9-07b
        "subject-fields": .properties, // renamed in S9-07b
    ]

    /// Parses a section id from history, the engine, or the sidebar. Use this
    /// rather than `init(rawValue:)` so retired ids keep resolving.
    init?(id: String) {
        if let section = WorkspaceSection(rawValue: id) ?? Self.legacyIDs[id] {
            self = section
        } else {
            return nil
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let section = WorkspaceSection(id: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown workspace section: \(raw)"
            )
        }
        self = section
    }

    /// The primary kind a Conclude section lists and opens; nil for Source and Configure sections.
    /// The one switch from a section to its kind: what the section says and draws is the kind's
    /// descriptor, so a new kind adds a case here and nowhere else.
    var primaryKind: EvidencePrimaryKind? {
        switch self {
        case .persons: .person
        case .events: .event
        case .places: .place
        case .organizations: .organization
        case .sources, .sourceTypes, .metadata, .properties: nil
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .sources: L10n.Workspace.sourcesTitle
        case .sourceTypes: L10n.Workspace.sourceTypesTitle
        case .metadata: L10n.Workspace.metadataTitle
        case .properties: L10n.Workspace.propertiesTitle
        case .persons, .events, .places, .organizations: concludeKind.descriptor.copy.sectionTitle
        }
    }

    /// The sidebar row's and history row's icon: a symbol for Source and
    /// Configure, the kind's mark for Conclude (S10-19).
    var glyph: PVGlyph {
        switch self {
        case .sources: .symbol(.library)
        case .sourceTypes: .symbol(.tag)
        case .metadata: .symbol(.list)
        case .properties: .symbol(.listTree)
        case .persons, .events, .places, .organizations: .mark(concludeKind.markKey)
        }
    }

    /// The kind of a Conclude section; only read in the arms that name the four.
    private var concludeKind: EvidencePrimaryKind {
        guard let kind = primaryKind else { preconditionFailure("\(rawValue) is not a Conclude section") }
        return kind
    }
}
