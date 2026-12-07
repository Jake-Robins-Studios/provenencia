import Foundation

@testable import Provenencia

/// A file in this repo by its path from the repo root: the way a test reaches a Go-written
/// `testdata` file. The root is found from this source file.
func repoFileURL(_ path: String) -> URL {
    URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent(path)
}

/// Where Go's `TestSubjectTypePresentationsFile` pins the presentations the engine sends.
private let subjectTypePresentationsPath = "api/ffi/handlers/testdata/subject_type_presentations.json"

private struct GoPresentationsFile: Decodable {
    struct Row: Decodable {
        var typeKey: String
        var l10nKey: String
        var iconSymbol: String
        var role: String
        var placeable: Bool
        var paletteSort: Int
        var requiresCitationAtCreate: Bool
        var label: String

        var presentation: CatalogSubjectTypePresentation {
            CatalogSubjectTypePresentation(
                typeKey: typeKey, l10nKey: l10nKey, iconSymbol: iconSymbol, role: role,
                placeable: placeable, paletteSort: paletteSort,
                requiresCitationAtCreate: requiresCitationAtCreate, label: label
            )
        }
    }

    var types: [Row]
}

/// Every subject type's presentation as Go sends it, by type key, read from
/// `api/ffi/handlers/testdata/subject_type_presentations.json`. Throws when the file cannot be
/// read or decoded.
func goSubjectTypePresentations() throws -> [String: CatalogSubjectTypePresentation] {
    let file = try JSONDecoder().decode(
        GoPresentationsFile.self, from: Data(contentsOf: repoFileURL(subjectTypePresentationsPath))
    )
    return Dictionary(uniqueKeysWithValues: file.types.map { ($0.typeKey, $0.presentation) })
}
