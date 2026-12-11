import Foundation

/// How a host opens an Artifact's file in the viewer: the one place that reads its media type.
extension CatalogArtifact {
    /// What the viewer makes of the file; `.unsupported` with no file.
    var viewerKind: ArtifactViewerKind {
        ArtifactViewerKind.classify(mediaType: file?.mediaType ?? "")
    }

    /// What ``ArtifactViewerModel/load(_:)`` takes for this Artifact's file.
    func viewerSource(projectDir: String) -> ArtifactViewerSource {
        let relPath = (file?.relPath ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let mediaType = file?.mediaType ?? ""
        return ArtifactViewerSource(
            projectDir: projectDir,
            relPath: relPath,
            mediaType: mediaType.isEmpty ? "application/octet-stream" : mediaType,
            typeIdentifiers: file?.typeIdentifiers ?? []
        )
    }
}
