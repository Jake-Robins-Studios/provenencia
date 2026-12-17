import Foundation

/// How a host opens an Artifact's file in the viewer: the one place that reads its media type.
extension CatalogArtifact {
    /// What the viewer makes of the file; `.unsupported` with no file.
    var viewerKind: ArtifactViewerKind {
        ArtifactViewerKind.classify(mediaType: file?.mediaType ?? "")
    }

    /// What ``ArtifactViewerModel/load(_:)`` takes for this Artifact's file.
    func viewerSource(projectDir: String) -> ArtifactViewerSource {
        (file ?? Self.noFile).viewerSource(projectDir: projectDir)
    }

    /// The empty file an Artifact without one opens as, so the viewer's fallback media type is spelled once.
    private static var noFile: CatalogFileRef {
        CatalogFileRef(id: "", relPath: "", originalFilename: "", mediaType: "", byteSize: 0)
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
