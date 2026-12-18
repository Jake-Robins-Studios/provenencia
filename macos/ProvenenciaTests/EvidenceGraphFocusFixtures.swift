import Foundation
@testable import Provenencia

/// The three cards of the card focus tests: John Henry Hale (a Person at cell 2,2 with rows Name and
/// Birth date), Mary Ann Hale (a Person at cell 9,2 with the row Age) and the 1880 census household
/// (an Event at cell 2,8). Tab order: John, Mary, the census.
@MainActor
enum FocusGraph {
    static let john = "sub-john"
    static let mary = "sub-mary"
    static let census = "sub-census"
    static let johnName = EvidenceSubjectCard.editPropertyActionID(observationID: "obs-name")
    static let johnBirth = EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")

    /// The graph's rows and cells without the cards `removing`, the rows `removingRows`, and with John
    /// filed under a canonical entity when `promoted`.
    static func rows(
        graphID: String, promoted: Bool = false, removing: Set<String> = [], removingRows: Set<String> = []
    ) -> (rows: EvidenceGraphRows, cells: [String: CatalogGridCell]) {
        func subject(_ id: String, _ type: String, _ label: String) -> CatalogSubject {
            CatalogSubject(
                id: id, ref: "CPR-\(id)", sourceID: "src-1", subjectTypeID: type, label: label, description: ""
            )
        }
        let subjects = [
            subject(john, "type-person", "John Henry Hale"),
            subject(mary, "type-person", "Mary Ann Hale"),
            subject(census, "type-event", "1880 census household"),
        ].filter { !removing.contains($0.id) }
        let observations = [
            entryObservation(
                id: "obs-name", citationID: "cit-1", subjectID: john, property: entryName, nameForm: "John Henry Hale"
            ),
            entryObservation(
                id: "obs-birth", citationID: "cit-1", subjectID: john, property: entryBirthDate,
                date: CatalogDateValueInput(kind: "point", qualifier: DateQualifier.about, startYear: 1838)
            ),
            entryObservation(id: "obs-age", citationID: "cit-1", subjectID: mary, property: entryAge, valueInteger: 38),
        ].filter { !removing.contains($0.subjectID) && !removingRows.contains($0.id) }
        let memberships = promoted ? [
            CatalogSubjectMembership(
                subjectID: john, claimID: "claim-1",
                entity: CatalogCanonicalEntity(id: "ent-1", ref: "PER-7KD45", subjectTypeID: "type-person", label: ""),
                kind: "person"
            ),
        ] : []
        let cells = [john: (2, 2), mary: (9, 2), census: (2, 8)].filter { !removing.contains($0.key) }
            .mapValues { CatalogGridCell(gridX: Int64($0.0), gridY: Int64($0.1)) }
        return (
            EvidenceGraphRows(graphId: graphID, subjects: subjects, observations: observations, memberships: memberships),
            cells
        )
    }
}

/// A graph model showing the three `FocusGraph` cards, on `entryGraphModel` (its Artifact and Citations).
@MainActor
func focusGraphModel(projectDir: String, graphID: String, promoted: Bool = false) async throws -> EvidenceGraphModel {
    let (model, _) = try await entryGraphModel(projectDir: projectDir, graphID: graphID)
    reseedFocusGraph(model, promoted: promoted)
    return model
}

/// Replaces the model's graph with the three cards, less `removing`, the rows `removingRows`.
@MainActor
func reseedFocusGraph(
    _ model: EvidenceGraphModel, promoted: Bool = false, removing: Set<String> = [], removingRows: Set<String> = []
) {
    let graph = FocusGraph.rows(
        graphID: model.graphID, promoted: promoted, removing: removing, removingRows: removingRows
    )
    seedEvidenceGraph(model.session, graphID: model.graphID, rows: graph.rows, cells: graph.cells)
}
