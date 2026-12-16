import Foundation

/// The Connect sheet's state: the two ends, the term the rule asks for, the Citation the connection
/// cites, whether a write runs and its error. The sheet holds it in its own case and writes it back
/// around the save, as the Move draft does (an enum case's struct cannot publish from async code);
/// the rules are here. One draft serves a new connection and the edit of a saved one's term.
struct EvidenceConnectDraft: Equatable {
    enum Mode: Equatable {
        /// Two cards picked, nothing written.
        case new
        /// A saved connection's term: `termRow` is the row its sentence reads it from, nil when there is none.
        case edit(bridgeID: String, termRow: CatalogObservation?)
    }

    let mode: Mode
    /// The ends in pick order (new) or the bridge's (edit), and the chosen term.
    var values: ObservationBridgeValues
    /// The ends in the order the sentence reads them.
    let endpointAID: String
    let endpointBID: String
    /// The bridge kind the rule makes; nil when the type has none (the subtitle is then empty).
    let bridgeKind: EvidenceBridgeKind?
    /// The term Property the rule asks for: Role, Relationship type.
    let termProperty: CatalogProperty
    /// The Citation the connection cites: the selected one (new) or its sentence's first row's (edit).
    let citationID: String
    /// "Cites CIT-7K2QM · …", fixed when the sheet opened.
    let citationLine: String
    /// The connection's ref (edit); empty until a new one is written.
    let ref: String
    /// The term the sheet opened with; empty for a new connection.
    let baselineTermID: String
    /// The new term being typed; nil while the field is hidden.
    var newTerm: ObservationNewTermDraft?
    var error: String?
    var isSaving = false

    /// Connect (Save) is open for a New term with a character, or a chosen term (a changed one when editing),
    /// while no write runs.
    var canConfirm: Bool {
        guard !isSaving else { return false }
        if let newTerm { return newTerm.canConfirm }
        return !values.termID.isEmpty && values.termID != baselineTermID
    }

    /// The sheet holds typed work only while the New term field holds text: a list pick is one click to redo.
    var isDirty: Bool { newTerm?.isDirty ?? false }
}
