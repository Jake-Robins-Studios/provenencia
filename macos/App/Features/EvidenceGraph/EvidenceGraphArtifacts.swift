import Foundation

/// The Artifacts an Evidence graph links, as the Citations control lists them. Pure
/// rules: which Artifacts are rows, which one is shown when none is remembered, and
/// how a file's kind is named.
enum EvidenceGraphArtifacts {
    struct Row: Equatable {
        var artifact: CatalogArtifact
        var isCover: Bool

        var id: String { artifact.id }

        /// The Artifact's file path when the system can open it; nil for no file,
        /// an empty `fileID` or a blank path.
        var openableRelPath: String? { artifact.openableRelPath }

        /// `CatalogArtifact.fileDisplayName` for this row's file.
        var displayFilename: String { artifact.fileDisplayName }
    }

    /// Every Artifact the graph links, in workspace order.
    static func linked(_ artifacts: [CatalogArtifact], coverArtifactID: String?) -> [Row] {
        artifacts.map { Row(artifact: $0, isCover: $0.id == coverArtifactID) }
    }

    /// The Artifact shown when none is chosen: `selectedID` when listed, else the one
    /// with the most Citations, the cover on a tie, then the first with an openable
    /// file, then the first. The composer and the graph both open on it.
    static func defaultID(in rows: [Row], citationCounts: [String: Int], selectedID: String?) -> String? {
        if let selectedID, rows.contains(where: { $0.id == selectedID }) {
            return selectedID
        }
        guard !rows.isEmpty else { return nil }
        let maxCount = rows.map { citationCounts[$0.id, default: 0] }.max() ?? 0
        let leaders = rows.filter { citationCounts[$0.id, default: 0] == maxCount }
        if leaders.count == 1 { return leaders[0].id }
        if let cover = leaders.first(where: \.isCover) { return cover.id }
        return leaders.first(where: { $0.openableRelPath != nil })?.id ?? leaders.first?.id
    }

    /// Short kind word for a file's media type. Format names are verbatim
    /// tokens. Other families reuse the citation composer's words.
    static func kindToken(mediaType: String) -> String {
        switch mediaType {
        case "image/jpeg", "image/jpg": return "JPEG"
        case "image/png": return "PNG"
        case "image/tiff", "image/tif": return "TIFF"
        case "image/gif": return "GIF"
        case "image/webp": return "WEBP"
        case "application/pdf": return L10n.string(L10n.CitationComposer.artifactKindPDF)
        default:
            if mediaType.hasPrefix("image/") {
                return L10n.string(L10n.CitationComposer.artifactKindImage)
            }
            return L10n.string(L10n.CitationComposer.artifactKindUnknown)
        }
    }
}
