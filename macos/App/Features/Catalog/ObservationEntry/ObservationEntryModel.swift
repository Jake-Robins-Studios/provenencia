import Foundation

/// The one home of Observation entry for a graph: the vocabulary read, the
/// term lists it needs warmed, and the Observation and term writes. It holds no
/// draft and no view state; hosts (the Citation composer, the card, the Connect
/// sheet) keep their own drafts and call the rules on `ObservationRowValues`
/// and `ObservationBridgeValues` first. Not `@Observable`: what it reads are the
/// session's observed handles, so a view reading `vocabulary` still updates.
@MainActor
final class ObservationEntryModel {
    let store: any GenealogyStore
    let session: WorkspaceSession
    let userID: String
    let graphID: String

    init(store: any GenealogyStore, session: WorkspaceSession, userID: String, graphID: String) {
        self.store = store
        self.session = session
        self.userID = userID
        self.graphID = graphID
    }

    private var projectDir: String { session.projectKey.projectDir }
    private var fieldsKey: CatalogQueryKey { .propertiesWorkspace(project: session.projectKey) }
    private var connectRulesKey: CatalogQueryKey { .connectRules(project: session.projectKey) }

    private func termsKey(propertyID: String) -> CatalogQueryKey {
        .propertyTerms(project: session.projectKey, propertyId: propertyID)
    }

    private var fieldsSnapshot: PropertiesSnapshot {
        let handle: QueryHandle<PropertiesSnapshot>? = session.queryHandle(fieldsKey)
        return handle?.value ?? .empty
    }

    /// The vocabulary, built once per change of the graph snapshot, the fields,
    /// the connect rules and each term list.
    var vocabulary: ObservationVocabulary {
        let fields = fieldsSnapshot
        let termIDs = Self.termPropertyIDs(in: fields)
        let inputs: [DerivedInput] = [
            .derived(.evidenceGraphContent(graphID: graphID)), .key(fieldsKey), .key(connectRulesKey),
        ] + termIDs.map { DerivedInput.key(termsKey(propertyID: $0)) }
        return session.derived(.observationVocabulary(graphID: graphID), inputs: inputs) {
            let rulesHandle: QueryHandle<[CatalogConnectRule]>? = session.queryHandle(connectRulesKey)
            var termLists: [String: [CatalogPropertyTerm]] = [:]
            for propertyID in termIDs {
                let handle: QueryHandle<[CatalogPropertyTerm]>? = session.queryHandle(termsKey(propertyID: propertyID))
                if let value = handle?.value {
                    termLists[propertyID] = value
                }
            }
            return ObservationVocabulary.make(
                fields: fields,
                snapshot: session.evidenceGraphContent(graphID: graphID),
                rules: rulesHandle?.value ?? [],
                termsByPropertyID: termLists
            )
        }
    }

    /// The term-valued Property ids of `fields`, sorted.
    private static func termPropertyIDs(in fields: PropertiesSnapshot) -> [String] {
        var ids = Set(
            fields.properties
                .filter { $0.valueType == PropertyValueType.term.rawValue }
                .map(\.id)
        )
        for typeFields in fields.propertiesByTypeID.values {
            for field in typeFields where field.property.valueType == PropertyValueType.term.rawValue {
                ids.insert(field.property.id)
            }
        }
        return ids.sorted()
    }

    /// Loads the term list of every term-valued Property, so the vocabulary
    /// reads them. The Properties read comes first.
    func warmTerms() async {
        let _: QueryHandle<PropertiesSnapshot> = session.query(fieldsKey)
        let fields: PropertiesSnapshot? = await session.readyValue(fieldsKey)
        for id in Self.termPropertyIDs(in: fields ?? fieldsSnapshot) {
            await warmTerms(for: id)
        }
    }

    func warmTerms(for propertyID: String) async {
        let key = termsKey(propertyID: propertyID)
        let _: QueryHandle<[CatalogPropertyTerm]> = session.query(key)
        _ = await session.readyValue(key) as [CatalogPropertyTerm]?
    }

    // MARK: Writes. Each applies its own effects.

    func addObservations(
        _ drafts: [CatalogObservationDraft],
        citationID: String
    ) async throws -> [CatalogObservation] {
        let written = try await session.saving {
            try await store.addObservationsToCitation(
                projectDir: projectDir,
                userID: userID,
                citationID: citationID,
                observations: drafts
            )
        }
        session.apply(written.1, .wroteEvidenceGraph(graphId: graphID, writes: written.0.map { .observation($0) }))
        return written.0
    }

    /// `depictionInput` is a new region and image for a depiction Observation;
    /// nil keeps the saved one.
    func updateObservation(
        _ observation: CatalogObservation,
        depictionInput: CatalogDepictionValueInput? = nil
    ) async throws -> CatalogObservation {
        let written = try await session.saving {
            try await store.updateObservation(
                projectDir: projectDir,
                userID: userID,
                observation: observation,
                depictionInput: depictionInput
            )
        }
        session.apply(written.1, .wroteEvidenceGraph(graphId: graphID, writes: [.observation(written.0)]))
        return written.0
    }

    /// Points the Observation at another Citation. A connection row brings its connection's other
    /// rows on the same Citation. Returns every row that moved; the graph patch replaces each by id.
    @discardableResult
    func moveObservation(id: String, toCitation citationID: String) async throws -> [CatalogObservation] {
        let moved = try await session.saving {
            try await store.moveObservation(
                projectDir: projectDir,
                userID: userID,
                observationID: id,
                citationID: citationID
            )
        }
        session.apply(moved.1, .wroteEvidenceGraph(graphId: graphID, writes: moved.0.map { .observation($0) }))
        return moved.0
    }

    func deleteObservation(id: String) async throws {
        let effects = try await session.saving {
            try await store.deleteObservation(
                projectDir: projectDir,
                userID: userID,
                observationID: id
            )
        }
        // The effects' `deleted` id drops the row from the cached graph; the empty write names the
        // graph, so no reload follows (`CatalogQueryPatch.evidenceGraphWrite()`).
        session.apply(effects, .wroteEvidenceGraph(graphId: graphID, writes: []))
    }

    /// Creates the bridge between the write's ends, with its edge Observations, on the Citation.
    func addBridge(
        _ write: ObservationBridgeWrite,
        citationID: String
    ) async throws -> (bridge: CatalogSubject, observations: [CatalogObservation]) {
        let created = try await session.saving {
            try await store.createCitedBridge(
                projectDir: projectDir,
                userID: userID,
                fromSubjectID: write.fromSubjectID,
                toSubjectID: write.toSubjectID,
                bridgeTypeKey: write.bridgeTypeKey,
                description: "",
                artifactID: "",
                locatorJSON: "",
                transcription: "",
                citationDescription: "",
                transcriptionUncertain: false,
                transcriptionNote: "",
                citationNotes: [],
                observations: write.observations,
                citationID: citationID
            )
        }
        session.apply(created.3)
        return (created.0, created.2)
    }

    /// A researcher's term for a term-valued Property. It is in `vocabulary` when this returns.
    func addTerm(propertyID: String, label: String) async throws -> CatalogPropertyTerm {
        let (term, effects) = try await session.saving {
            try await store.createPropertyTerm(
                projectDir: projectDir,
                userID: userID,
                propertyID: propertyID,
                label: label,
                description: ""
            )
        }
        session.apply(effects)
        await warmTerms(for: propertyID)
        return term
    }
}
