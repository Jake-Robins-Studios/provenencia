import Foundation

/// The Move to Citation sheet's state: the row or sentence being moved, where it is now, what the
/// researcher chose, whether the write runs, and its error. The sheet holds it in its own case
/// and writes it back around the save, as the New term draft does (an enum case's struct cannot
/// publish from async code); the rules are here.
struct EvidenceMoveDraft: Equatable {
    /// What the sheet moves: a row, a picture row (which stays on its Artifact), or a connection's sentence.
    enum Moving: Equatable {
        case row
        case picture
        case sentence
    }

    /// The Observation sent: the row, or the sentence's first row (the engine brings the rest).
    let observationID: String
    let moving: Moving
    /// The row's words or the sentence, fixed when the sheet opened.
    let subtitle: String
    /// The ref the toast names: the row's `OBS-` ref, or the connection Subject's.
    let ref: String
    /// The Citation the row cites now, and its Artifact.
    let currentCitationID: String
    let currentArtifactID: String
    /// The Artifact the Citation selector lists.
    var artifactID: String
    /// The chosen Citation; empty until one is chosen.
    var citationID = ""
    var error: String?
    var isSaving = false

    init(
        observationID: String,
        moving: Moving,
        subtitle: String,
        ref: String,
        currentCitationID: String,
        currentArtifactID: String
    ) {
        self.observationID = observationID
        self.moving = moving
        self.subtitle = subtitle
        self.ref = ref
        self.currentCitationID = currentCitationID
        self.currentArtifactID = currentArtifactID
        artifactID = currentArtifactID
    }

    /// Move is open for a chosen Citation that is not the current one, while no save runs.
    var canConfirm: Bool {
        !citationID.isEmpty && citationID != currentCitationID && !isSaving
    }

    /// A picture stays on its Artifact: its Artifact selector is off.
    var choosesArtifact: Bool { moving != .picture }
}
