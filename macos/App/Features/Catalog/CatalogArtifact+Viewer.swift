import Foundation

/// How a host opens an Artifact's file in the viewer: the one place that reads its media type.
extension CatalogArtifact {
    /// What the viewer makes of the file; `.unsupported` with no file.
    var viewerKind: ArtifactViewerKind {
        ArtifactViewerKind.classify(mediaType: file?.mediaType ?? "")
    }

    /// What ``ArtifactViewerModel/load(_:)`` takes for this Artifact's file.
    func viewerSource(projectDir: String) -> ArtifactViewerSource {
        guard let file else {
            return ArtifactViewerSource(projectDir: projectDir, relPath: "", mediaType: "application/octet-stream", typeIdentifiers: [])
        }
        return file.viewerSource(projectDir: projectDir)
    }
}

extension CatalogFileRef {
    /// What ``ArtifactViewerModel/load(_:)`` takes for this file.
    func viewerSource(projectDir: String) -> ArtifactViewerSource {
        ArtifactViewerSource(
            projectDir: projectDir,
            relPath: relPath.trimmingCharacters(in: .whitespacesAndNewlines),
            mediaType: mediaType.isEmpty ? "application/octet-stream" : mediaType,
            typeIdentifiers: typeIdentifiers
        )
    }
}
