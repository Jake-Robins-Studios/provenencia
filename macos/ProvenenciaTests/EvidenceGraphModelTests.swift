import Foundation
import Testing
@testable import Provenencia

@Suite(.serialized)
@MainActor
struct EvidenceGraphModelTests {
    private let projectDir = ArtifactFileFixtures.uniqueProjectDir()
    private let sourceID = "src-1"
    private let graphID = "g-1"
    private let personTypeID = "type-person"

    private func makeStore() -> FakeStore {
        let store = FakeStore()
        store.subjectTypesByProject[projectDir] = [
            CatalogSubjectType(
                id: personTypeID,
                key: "person",
                origin: "provenencia",
                label: "Person",
                description: "",
                refPrefix: "PER",
                candidateRefPrefix: "CPR"
            ),
            CatalogSubjectType(
                id: "type-event",
                key: "event",
                origin: "provenencia",
                label: "Event",
                description: "",
                refPrefix: "EVT",
                candidateRefPrefix: "CEV"
            ),
            CatalogSubjectType(
                id: "type-location",
                key: "location",
                origin: "provenencia",
                label: "Location",
                description: "",
                refPrefix: "LOC",
                candidateRefPrefix: "CLO"
            ),
            CatalogSubjectType(
                id: "type-participation",
                key: "participation",
                origin: "provenencia",
                label: "Participation",
                description: "",
                refPrefix: "PTN",
                candidateRefPrefix: "CPA"
            ),
            CatalogSubjectType(
                id: "type-relationship",
                key: "relationship",
                origin: "provenencia",
                label: "Relationship",
                description: "",
                refPrefix: "REL",
                candidateRefPrefix: "CRL"
            ),
            CatalogSubjectType(
                id: "type-place",
                key: "place",
                origin: "provenencia",
                label: "Place",
                description: "",
                refPrefix: "PLC",
                candidateRefPrefix: "CPL"
            ),
            CatalogSubjectType(
                id: "type-organization",
                key: "organization",
                origin: "provenencia",
                label: "Organization",
                description: "",
                refPrefix: "ORG",
                candidateRefPrefix: "COR"
            ),
        ]
        store.propertiesByProject[projectDir] = [
            CatalogProperty(
                id: "prop-role",
                key: "role",
                origin: "provenencia",
                label: "Role",
                description: "",
                valueType: "term"
            ),
            CatalogProperty(
                id: "prop-rel-type",
                key: "relationship_type",
                origin: "provenencia",
                label: "Relationship type",
                description: "",
                valueType: "term"
            ),
        ]
        store.propertyTermsByProperty["prop-role"] = [
            CatalogPropertyTerm(
                id: "term-witness",
                propertyID: "prop-role",
                key: "witness",
                origin: "provenencia",
                label: "Witness",
                description: ""
            ),
        ]
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: ["art-0", "a", "b", "c"]
            ),
        ]
        store.propertyTermsByProperty["prop-rel-type"] = [
            CatalogPropertyTerm(
                id: "term-spouse",
                propertyID: "prop-rel-type",
                key: "spouse",
                origin: "provenencia",
                label: "Spouse",
                description: ""
            ),
        ]
        store.nextWriteEffects = CatalogWriteEffects(evidenceGraphs: [graphID])
        return store
    }

    private func seedFields(_ session: WorkspaceSession, store: FakeStore) {
        session.setQueryValue(
            CatalogQueryKey.propertiesWorkspace(project: session.projectKey),
            value: PropertiesSnapshot(
                properties: store.propertiesByProject[projectDir] ?? [],
                types: store.subjectTypesByProject[projectDir] ?? [],
                propertiesByTypeID: store.subjectTypePropertiesByType,
                presentationsByKey: [:]
            )
        )
    }

    /// Session graph payload.
    private func graphRows(
        graphId: String,
        subjects: [CatalogSubject],
        observations: [CatalogObservation] = [],
        memberships: [CatalogSubjectMembership] = []
    ) -> EvidenceGraphRows {
        EvidenceGraphRows(
            graphId: graphId,
            subjects: subjects,
            observations: observations,
            memberships: memberships
        )
    }

    /// Puts card `id` on the canvas at a cell, in the positions key the model reads.
    private func placeCard(_ model: EvidenceGraphModel, _ id: String, _ gridX: Int64, _ gridY: Int64) {
        var cells: [String: CatalogGridCell] = model.session.queryHandle(model.positionsKey)?.value ?? [:]
        cells[id] = CatalogGridCell(gridX: gridX, gridY: gridY)
        model.session.setQueryValue(model.positionsKey, value: cells)
    }

    private func makeModel(store: FakeStore) -> EvidenceGraphModel {
        let session = WorkspaceSession(
            projectKey: ProjectKey(projectDir: projectDir),
            store: store
        )
        // The canvas is on screen, so its graph key reloads on a write instead of going stale.
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        return EvidenceGraphModel(
            graphID: graphID,
            sourceID: sourceID,
            session: session,
            store: store,
            userID: "user-1"
        )
    }

    /// One card's move by `dx`, `dy` cells from its cell.
    private func cellMove(
        _ id: String, _ gridX: Int64, _ gridY: Int64, by dx: Int64, _ dy: Int64
    ) -> EvidenceGraphPositionWriter.Move {
        EvidenceGraphPositionWriter.Move(
            subjectID: id,
            from: CatalogGridCell(gridX: gridX, gridY: gridY),
            to: CatalogGridCell(
                gridX: EvidenceGraphPlacement.offsetCell(gridX, by: dx),
                gridY: EvidenceGraphPlacement.offsetCell(gridY, by: dy)
            )
        )
    }

    private func hasCreateSheet(_ model: EvidenceGraphModel) -> Bool {
        if case .create = model.sheet { true } else { false }
    }

    private func createCell(_ model: EvidenceGraphModel) -> CatalogGridCell? {
        if case .create(_, let cell, _) = model.sheet { cell } else { nil }
    }

    @Test func canvasLabelNamesTheGraph() {
        let store = makeStore()
        let model = makeModel(store: store)
        #expect(model.canvasAccessibilityLabel == L10n.string(L10n.Workspace.evidenceGraphTitle))

        model.session.setQueryValue(model.session.evidenceGraphsKey, value: [
            evidenceGraph(graphID, sourceID: sourceID, name: "Jones household"),
        ])
        #expect(model.canvasAccessibilityLabel == "Evidence graph, Jones household")

        model.tool = .connect(origin: nil)
        #expect(model.canvasAccessibilityLabel == L10n.string(model.connectArmedHint))
    }

    /// Card copy is formatted once per snapshot, matches the card formatters,
    /// and rebuilds when the graph rows change.
    @Test func displayTextFollowsTheSnapshot() throws {
        let store = makeStore()
        let model = makeModel(store: store)
        let types = store.subjectTypesByProject[projectDir] ?? []
        func rows(label: String) -> EvidenceGraphRows {
            EvidenceGraphRows(
                graphId: graphID,
                subjects: [CatalogSubject(
                    id: "s1",
                    ref: "CPR-1",
                    sourceID: sourceID,
                    subjectTypeID: personTypeID,
                    label: label,
                    description: ""
                )]
            )
        }

        let session = model.session
        let graphKey = CatalogQueryKey.evidenceGraph(project: session.projectKey, graphId: graphID)
        let fieldsKey = CatalogQueryKey.propertiesWorkspace(project: session.projectKey)
        var fields = PropertiesSnapshot.empty
        fields.types = types
        session.setQueryValue(fieldsKey, value: fields)
        session.setQueryValue(
            CatalogQueryKey.evidenceGraphPositions(project: session.projectKey, graphId: graphID),
            value: ["s1": CatalogGridCell(gridX: 0, gridY: 0)]
        )
        session.setQueryValue(graphKey, value: rows(label: "Wm Robins"))
        let text = model.displayText
        let placed = try #require(model.displaySnapshot.subjects.first)
        #expect(text[subject: placed].accessibilityLabel == EvidenceSubjectCard.accessibilityLabel(for: placed))
        #expect(text[subject: placed].footerActionName == EvidenceSubjectCard.footerAccessibilityActionName(for: placed))
        #expect(text[subject: placed].deleteActionName == L10n.EvidenceGraph.deleteAccessibility(
            kind: "person", label: "Wm Robins", ref: "CPR-1"
        ))
        #expect(model.displayText == model.displayText)
        #expect(session.derivedBuildCount(.evidenceGraphText(graphID: graphID)) == 1)

        session.setQueryValue(graphKey, value: rows(label: "William Robins"))
        let renamedPlaced = try #require(model.displaySnapshot.subjects.first)
        #expect(model.displayText[subject: renamedPlaced].accessibilityLabel.contains("William Robins"))
        #expect(session.derivedBuildCount(.evidenceGraphText(graphID: graphID)) == 2)
    }

    @Test func prepareCachesPrimaryTypeIDs() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.typeIDByKind["person"] == personTypeID)
        #expect(model.typeIDByKind["event"] == "type-event")
        #expect(model.typeIDByKind["location"] == "type-location")
        #expect(model.typeIDByKind["participation"] == "type-participation")
    }

    @Test func duplicateTypeKeysKeepTheFirstAndNeverRepeatInThePalette() async throws {
        let store = makeStore()
        store.subjectTypePresentations = [
            "person": catalogSubjectTypePresentation("person", sort: 0),
            "event": catalogSubjectTypePresentation("event", sort: 1),
            "place": catalogSubjectTypePresentation("place", sort: 2),
        ]
        store.subjectTypesByProject[projectDir]?.append(
            CatalogSubjectType(
                id: "type-person-2",
                key: "person",
                origin: "user",
                label: "Person again",
                description: "",
                refPrefix: "PE2",
                candidateRefPrefix: "CP2"
            )
        )
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.typeIDByKind["person"] == personTypeID)
        #expect(model.typeLabelByKind["person"] == "Person")
    }

    @Test func confirmCreateWritesSubjectAndPositionThenDisarms() async throws {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let _: QueryHandle<EvidenceGraphRows> = model.session.query(
            CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        )

        model.toggle(.place(.person))
        model.beginCreate(at: CGPoint(x: 4_100, y: 4_140))
        let gridX = 2 + EvidenceGraphPlacement.originReserveCells
        let gridY = 3 + EvidenceGraphPlacement.originReserveCells
        #expect(hasCreateSheet(model))
        #expect(createCell(model) == CatalogGridCell(gridX: gridX, gridY: gridY))
        model.sheet?.form?.draft.label = "Alice"
        store.recordedCalls = []

        let id = await model.confirmCreate().row
        #expect(id != nil)
        #expect(model.tool == nil)
        #expect(hasCreateSheet(model) == false)
        #expect(store.recordedCalls.contains {
            $0.hasPrefix("createSubject") && $0.contains("placement=\(gridX),\(gridY)")
        })
        #expect(store.recordedCalls.contains { $0.hasPrefix("setSubjectPosition") } == false)

        let subjects = try await store.listSubjects(projectDir: projectDir, graphID: graphID)
        #expect(subjects.count == 1)
        #expect(subjects.first?.label == "Alice")
        let positions = try await store.listSubjectPositions(projectDir: projectDir, graphID: graphID)
        #expect(positions.first?.gridX == gridX)
        #expect(positions.first?.gridY == gridY)

        // Session must re-query so the canvas leaves the stale empty snapshot.
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(
            CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        )
        let requeried = await waitUntil(timeout: .seconds(10)) { handle?.value?.subjects.isEmpty == false }
        #expect(requeried)
        #expect(handle?.value?.subjects.count == 1)
        #expect(handle?.value?.subjects.first?.label == "Alice")
    }

    @Test func cancelCreateDisarmsTool() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        model.toggle(.place(.event))
        model.beginCreate(at: .zero)
        model.cancelCreate()
        #expect(hasCreateSheet(model) == false)
        #expect(model.tool == nil)
        #expect(model.inputMode == .idle)
    }

    @Test func switchingPlaceKindClearsTheHoverCell() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        model.toggle(.place(.person))
        model.updateHover(gridPoint: CGPoint(x: 400, y: 400))
        #expect(model.hoverGridX != nil)
        #expect(model.ghostPlacedSubject() != nil)
        model.toggle(.place(.event))
        #expect(model.hoverGridX == nil)
        #expect(model.hoverGridY == nil)
        #expect(model.ghostPlacedSubject() == nil)
    }

    @Test func switchingToConnectClearsTheConnectHoverPoint() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        model.toggle(.connect(origin: nil))
        model.tool = .connect(origin: "p1")
        model.updateConnectHover(gridPoint: CGPoint(x: 400, y: 400))
        #expect(model.connectHoverPoint != nil)
        model.toggle(.connect(origin: nil))
        #expect(model.connectHoverPoint == nil)
    }

    @Test func inputModePlacingWhenArmedIdleWhenCreating() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.inputMode == .idle)
        model.toggle(.place(.person))
        #expect(model.inputMode == .placing(.person))
        let point = CGPoint(x: 130, y: 70)
        model.beginCreate(at: point)
        let cell = EvidenceGraphPlacement.cell(at: point)
        let draft = EvidenceGraphModel.CreateDraft(
            label: L10n.string(EvidencePrimaryKind.person.descriptor.copy.graphDefaultLabel),
            description: ""
        )
        #expect(model.sheet == .create(
            .person,
            at: CatalogGridCell(gridX: cell.gridX, gridY: cell.gridY),
            form: EvidenceGraphCardForm(draft: draft)
        ))
        #expect(model.tool == .place(.person))
        #expect(model.inputMode == .idle)
    }

    @Test func inputModeProjectsToolAndSheet() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.inputMode == .idle)
        model.tool = .connect(origin: nil)
        #expect(model.inputMode == .connecting)
        model.tool = .place(.person)
        model.beginCreate(at: CGPoint(x: 40, y: 40))
        #expect(model.sheet != nil)
        #expect(model.inputMode == .idle)
    }

    @Test func aSheetBlocksTheOther() {
        let (_, model) = groupModel()
        model.tool = .place(.person)
        model.beginCreate(at: CGPoint(x: 40, y: 40))
        model.beginEdit(subjectID: "p1")
        #expect(hasCreateSheet(model))

        let (_, editing) = groupModel()
        editing.beginEdit(subjectID: "p1")
        editing.tool = .place(.person)
        editing.beginCreate(at: CGPoint(x: 40, y: 40))
        #expect(editing.sheet?.editingSubjectID == "p1")
    }

    @Test func activateSubjectThenSelectOtherClearsActivation() {
        let store = makeStore()
        let model = makeModel(store: store)
        model.activateSubject(id: "a")
        #expect(model.selection.single == "a")
        #expect(model.selection.activated == "a")
        model.selectSubject(id: "b")
        #expect(model.selection.single == "b")
        #expect(model.selection.activated == nil)
        model.activateSubject(id: "b")
        model.deactivateSubject()
        #expect(model.selection.activated == nil)
        #expect(model.selection.single == "b")
    }

    @Test func moveSubjectPersistFailureRevertsAndToasts() async {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "A",
            description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s1"] = CatalogSubjectPosition(
            subjectID: "s1",
            gridX: 1,
            gridY: 2
        )
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: EvidenceGraphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s1", gridX: 1, gridY: 2)]).cellsBySubject
        )

        store.setSubjectPositionError = CoreInvokeError.coded(
            status: 1, code: "internal.unknown", kind: .internal, params: []
        )
        model.moveSubjects([cellMove("s1", 1, 2, by: 1, 0)])
        await model.positions.lastWrite?.value
        #expect(model.displaySnapshot.subjects.first?.gridX == 1)
        #expect(model.displaySnapshot.subjects.first?.gridY == 2)
        #expect(model.session.toasts.cards.first?.tone == .danger)
        #expect(model.session.toasts.cards.first?.title == L10n.string(L10n.EvidenceGraph.positionPersistFailedTitle))
    }

    /// T-5 (D-7, AC-3.1, AC-3.2): a request to open on a Subject or a bridge selects it and records where its
    /// card stands, once `prepare()` has ended or at once after; each request applies, so the same Subject
    /// asked twice is centered twice; an id the graph lacks selects nothing; no ask asks nothing.
    @Test func openRequestSelectsAndCentresEachTime() async throws {
        func seeded() -> FakeStore {
            let store = makeStore()
            store.subjectsByGraph[graphID] = [
                CatalogSubject(id: "s1", ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID, label: "A", description: ""),
                CatalogSubject(id: "s2", ref: "CPR-2", sourceID: sourceID, subjectTypeID: personTypeID, label: "B", description: ""),
                CatalogSubject(id: "b1", ref: "LOC-1", sourceID: sourceID, subjectTypeID: "type-location", label: "L", description: ""),
            ]
            store.subjectPositionsBySubject["s1"] = CatalogSubjectPosition(subjectID: "s1", gridX: 1, gridY: 2)
            store.subjectPositionsBySubject["s2"] = CatalogSubjectPosition(subjectID: "s2", gridX: 20, gridY: 30)
            store.subjectPositionsBySubject["b1"] = CatalogSubjectPosition(subjectID: "b1", gridX: 8, gridY: 9)
            return store
        }
        /// The centre of the card the canvas paints for `placed`: its laid-out frame at its origin.
        func paintedCenter(_ model: EvidenceGraphModel, _ placed: EvidenceCanvasCard.Placed) throws -> CGPoint {
            let snapshot = try #require(model.currentSnapshot())
            let card = model.canvasCard(placed, text: model.displayText, state: .resting, snapshot: snapshot, cardinalityByKey: [:])
            let frame = EvidenceCardShape(card: card).hitMap.cardFrame(origin: card.origin)
            return CGPoint(x: frame.midX, y: frame.midY)
        }

        // Asked before the reads have ended: applied after them.
        let model = makeModel(store: seeded())
        model.requestOpen(subjectID: "s2")
        #expect(model.selection.single == nil)
        await model.prepare()
        #expect(model.selection.single == "s2")
        let s2 = try #require(model.currentSnapshot()?.primary(id: "s2"))
        let expected = try paintedCenter(model, .subject(s2))
        #expect(model.pendingFocus == expected)

        // The canvas centers and lets go; the same Subject asked again is selected and centered again.
        model.clearPendingFocus()
        #expect(model.pendingFocus == nil)
        model.selectSubject(id: "s1")
        model.requestOpen(subjectID: "s2")
        #expect(model.selection.single == "s2")
        #expect(model.pendingFocus == expected)

        // Running prepare() again asks nothing: the researcher's selection stays.
        model.selectSubject(id: "s1")
        await model.prepare()
        #expect(model.selection.single == "s1")

        let bridgeModel = makeModel(store: seeded())
        await bridgeModel.prepare()
        bridgeModel.requestOpen(subjectID: "b1")
        #expect(bridgeModel.selection.single == "b1")
        let bridge = try #require(bridgeModel.currentSnapshot()?.bridge(id: "b1"))
        #expect(bridgeModel.pendingFocus == (try paintedCenter(bridgeModel, .bridge(bridge))))

        let goneModel = makeModel(store: seeded())
        await goneModel.prepare()
        goneModel.requestOpen(subjectID: "gone")
        #expect(goneModel.selection.single == nil)
        #expect(goneModel.pendingFocus == nil)

        let plainModel = makeModel(store: seeded())
        await plainModel.prepare()
        plainModel.requestOpen(subjectID: nil)
        #expect(plainModel.selection.single == nil)
        #expect(plainModel.pendingFocus == nil)
    }

    @Test func arrowAtTheGridEdgeStays() async {
        let store = makeStore()
        let limit = EvidenceGraphPlacement.cellLimit
        let subject = CatalogSubject(
            id: "s1", ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID,
            label: "A", description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s1"] = CatalogSubjectPosition(subjectID: "s1", gridX: limit, gridY: 2)
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: EvidenceGraphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s1", gridX: limit, gridY: 2)]).cellsBySubject
        )
        model.moveSubjects([cellMove("s1", limit, 2, by: 1, 0)])
        await model.positions.lastWrite?.value
        #expect(model.displaySnapshot.subjects.first?.gridX == limit)
        #expect(store.subjectPositionsBySubject["s1"]?.gridX == limit)
        #expect(model.session.toasts.cards.isEmpty)

        model.moveSubjects([cellMove("s1", Int64.max, Int64.min, by: 1, -1)])
        #expect(model.displaySnapshot.subjects.first?.gridX == limit)
        #expect(model.displaySnapshot.subjects.first?.gridY == -limit)
    }

    /// T-3 (AC-1.1, AC-1.2): a drop rebuilds the placed snapshot, never the content or the card text.
    @Test func aDropRebuildsNoCardText() async throws {
        let store = makeStore()
        func person(_ id: String) -> CatalogSubject {
            CatalogSubject(
                id: id, ref: "CPR-\(id)", sourceID: sourceID, subjectTypeID: personTypeID,
                label: id, description: ""
            )
        }
        let subjects = [person("s1"), person("s2")]
        let positions = [
            CatalogSubjectPosition(subjectID: "s1", gridX: 0, gridY: 0),
            CatalogSubjectPosition(subjectID: "s2", gridX: 6, gridY: 0),
        ]
        store.subjectsByGraph[graphID] = subjects
        for position in positions { store.subjectPositionsBySubject[position.subjectID] = position }
        let model = makeModel(store: store)
        await model.prepare()
        let session = model.session
        let text = DerivedValueID.evidenceGraphText(graphID: graphID)
        let content = DerivedValueID.evidenceGraphContent(graphID: graphID)
        let placed = DerivedValueID.placedEvidenceGraphSnapshot(graphID: graphID)

        _ = model.displayText
        _ = model.displaySnapshot
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 120, height: 40))
        _ = model.displayText
        await model.positions.lastWrite?.value
        _ = model.displayText
        let moved = try #require(model.displaySnapshot.subjects.first { $0.id == "s1" })
        #expect(moved.gridX == 3 && moved.gridY == 1)
        #expect(session.derivedBuildCount(text) == 1)
        #expect(session.derivedBuildCount(content) == 1)
        #expect(session.derivedBuildCount(placed) == 2)

        model.replacePrimarySelection(["s1", "s2"])
        _ = model.beginGroupDrag(anchor: "s1")
        store.recordedCalls = []
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 40, height: 0))
        await model.positions.lastWrite?.value
        _ = model.displayText
        #expect(store.recordedCalls.filter { $0.hasPrefix("setSubjectPosition") }.count == 2)
        #expect(session.derivedBuildCount(text) == 1)
        #expect(session.derivedBuildCount(content) == 1)
    }

    /// T-5 (AC-1.4, D-5): a drag commits nothing until the graph's positions have loaded.
    @Test func aMoveWaitsForTheLiveCells() {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s1", ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID,
            label: "A", description: ""
        )
        let model = makeModel(store: store)
        seedFields(model.session, store: store)
        model.session.setQueryValue(
            CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID),
            value: graphRows(graphId: graphID, subjects: [subject])
        )
        let moves = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 120, height: 40))
        #expect(moves.isEmpty)
        #expect(model.positions.lastWrite == nil)
        #expect(store.recordedCalls.filter { $0.hasPrefix("setSubjectPosition") }.isEmpty)
        // The rows alone draw no card.
        #expect(model.displaySnapshot.subjects.isEmpty)
    }

    /// T-17 (AC-2.7): a Subject created on the canvas reports its graph, and
    /// applying the effects alone reloads `.evidenceGraph` of that graph.
    @Test func subjectWriteEffectsReloadTheGraph() async throws {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows> = model.session.query(key)
        await waitForQuery(handle)
        store.nextWriteEffects = CatalogWriteEffects(evidenceGraphs: [graphID])
        let (created, effects) = try await store.createSubject(
            projectDir: projectDir, userID: "user-1", graphID: graphID,
            subjectTypeID: personTypeID, label: "Ada", description: "", placement: nil
        )
        #expect(effects.evidenceGraphs == [graphID])
        #expect(created.sourceID == sourceID)
        #expect(model.session.revalidatedKeys(for: effects).contains(key))
        model.session.apply(effects)
        await waitForQuery(handle)
        #expect(handle.value?.subjects.map(\.id) == [created.id])
    }

    /// T-17 (AC-1.4): every location the canvas builds names its graph and its Source.
    @Test func graphLocationsCarryTheGraph() async {
        let (_, model) = await promotableModel()
        let card = model.locations.promoteLocation(for: "s-james")
        let all = model.locations.promoteAllLocation()
        for location in [card, all] {
            #expect(location?.graphId == graphID)
            #expect(location?.sourceId == sourceID)
        }
        #expect(card?.sourceSurface == .promote)
    }

    @Test func connectExcludesPlacing() async throws {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()

        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        let event = CatalogSubject(
            id: "e1",
            ref: "CEV-1",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "Birth",
            description: ""
        )
        store.subjectsByGraph[graphID] = [person, event]
        store.subjectPositionsBySubject["p1"] = CatalogSubjectPosition(
            subjectID: "p1", gridX: 1, gridY: 1
        )
        store.subjectPositionsBySubject["e1"] = CatalogSubjectPosition(
            subjectID: "e1", gridX: 5, gridY: 1
        )

        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person, event]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "p1", gridX: 1, gridY: 1),
                    CatalogSubjectPosition(subjectID: "e1", gridX: 5, gridY: 1),
                ]).cellsBySubject
        )

        model.toggle(.connect(origin: nil))
        #expect(model.inputMode == .connecting)
        model.toggle(.place(.person))
        #expect(model.tool == .place(.person))
        #expect(model.inputMode == .placing(.person))

        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "p1")
        #expect(model.tool?.connectOrigin == "p1")
    }

    @Test func personPlaceConnectToastsAndKeepsOrigin() async {
        let (store, model) = await editableModel()

        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        let placeSubject = CatalogSubject(
            id: "pl1",
            ref: "CPL-1",
            sourceID: sourceID,
            subjectTypeID: "type-place",
            label: "Town",
            description: ""
        )
        store.subjectsByGraph[graphID] = [person, placeSubject]
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person, placeSubject]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "p1", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "pl1", gridX: 4, gridY: 0),
                ]).cellsBySubject
        )

        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "p1")
        await model.handleConnectPick(subjectID: "pl1")
        #expect(hasCreateSheet(model) == false)
        #expect(model.tool == .connect(origin: "p1"))
        #expect(model.tool?.connectOrigin == "p1")
        #expect(model.session.toasts.cards.first?.tone == .danger)
        let refusal = model.session.toasts.cards.first
        #expect(refusal?.title == L10n.string(L10n.EvidenceGraph.personPlaceTitle))
        #expect(refusal?.message == L10n.EvidenceGraph.personPlaceBody(person: "Alice", place: "Town"))
    }

    /// The graph's refusal toast reads the pair's copy, with the two cards' labels.
    @Test func refusedConnectReadsThePairsCopy() async {
        let (store, model) = await editableModel()
        func card(_ id: String, _ prefix: String, _ typeID: String, _ label: String) -> CatalogSubject {
            CatalogSubject(id: id, ref: "\(prefix)-\(id)", sourceID: sourceID, subjectTypeID: typeID, label: label, description: "")
        }
        let subjects = [
            card("o1", "COR", "type-organization", "Smith household"),
            card("o2", "COR", "type-organization", "Royal Air Force"),
            card("pl1", "CPL", "type-place", "12 Mill Lane, Leeds"),
            card("p1", "CPR", personTypeID, "John Smith"),
        ]
        store.subjectsByGraph[graphID] = subjects
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: subjects
            ),
            cells: (subjects.enumerated().map {
                    CatalogSubjectPosition(subjectID: $0.element.id, gridX: Int64($0.offset * 2), gridY: 0)
                }).cellsBySubject
        )
        func refusal(_ origin: (String, EvidencePrimaryKind, String), _ target: (String, EvidencePrimaryKind, String)) async
            -> (title: String?, message: String?)? {
            model.toggle(.connect(origin: nil))
            await model.handleConnectPick(subjectID: origin.0)
            await model.handleConnectPick(subjectID: target.0)
            let card = model.session.toasts.cards.first
            if let entry = model.session.toasts.entries.first { model.session.toasts.dismiss(entry.id) }
            model.toggle(.connect(origin: nil))
            return card.map { ($0.title, $0.message) }
        }
        let household = ("o1", EvidencePrimaryKind.organization, "Smith household")
        let place = ("pl1", EvidencePrimaryKind.place, "12 Mill Lane, Leeds")

        let organizationPlace = await refusal(household, place)
        #expect(organizationPlace?.title == L10n.string(L10n.EvidenceGraph.organizationPlaceTitle))
        #expect(organizationPlace?.message == "Bridge Smith household to an event held at 12 Mill Lane, Leeds.")
        let reversed = await refusal(place, household)
        #expect(reversed?.message == organizationPlace?.message)

        let personPlace = await refusal(("p1", .person, "John Smith"), place)
        #expect(personPlace?.title == L10n.string(L10n.EvidenceGraph.personPlaceTitle))
        #expect(personPlace?.message == L10n.EvidenceGraph.personPlaceBody(person: "John Smith", place: "12 Mill Lane, Leeds"))

        let twoOrganizations = await refusal(household, ("o2", .organization, "Royal Air Force"))
        #expect(twoOrganizations?.title == "No bridge joins this pair")
        #expect(twoOrganizations?.message == "Pick a different second subject, or press esc to cancel.")
    }

    @Test func invalidConnectPairToastsAndKeepsOrigin() async {
        let (store, model) = await editableModel()
        let e1 = CatalogSubject(
            id: "e1",
            ref: "CEV-1",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "A",
            description: ""
        )
        let e2 = CatalogSubject(
            id: "e2",
            ref: "CEV-2",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "B",
            description: ""
        )
        store.subjectsByGraph[graphID] = [e1, e2]
        store.subjectPositionsBySubject["e1"] = CatalogSubjectPosition(
            subjectID: "e1", gridX: 0, gridY: 0
        )
        store.subjectPositionsBySubject["e2"] = CatalogSubjectPosition(
            subjectID: "e2", gridX: 2, gridY: 0
        )
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [e1, e2]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "e1", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "e2", gridX: 2, gridY: 0),
                ]).cellsBySubject
        )

        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        await model.handleConnectPick(subjectID: "e2")
        #expect(hasCreateSheet(model) == false)
        #expect(model.tool?.connectOrigin == "e1")
        #expect(model.session.toasts.cards.first?.tone == .danger)
    }

    @Test func confirmEditUpdatesSubjectAndClosesSheet() async throws {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Old",
            description: "Was"
        )
        store.subjectsByGraph[graphID] = [person]
        store.subjectPositionsBySubject["p1"] = CatalogSubjectPosition(
            subjectID: "p1", gridX: 1, gridY: 2
        )
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "p1", gridX: 1, gridY: 2)]).cellsBySubject
        )

        model.beginEdit(subjectID: "p1")
        #expect(model.sheet?.editingSubjectID == "p1")
        #expect(model.sheet?.form?.draft.label == "Old")
        model.sheet?.form?.draft.label = "New name"
        model.sheet?.form?.draft.description = "Updated"
        let id = await model.confirmEdit()
        #expect(id == "p1")
        #expect(model.sheet == nil)
        #expect(store.subjectsByGraph[graphID]?.first?.label == "New name")
        #expect(store.subjectsByGraph[graphID]?.first?.description == "Updated")
    }

    @Test func failedOlderDragDoesNotRevertNewerMove() async throws {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "A",
            description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s1"] = CatalogSubjectPosition(
            subjectID: "s1", gridX: 1, gridY: 2
        )
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: EvidenceGraphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s1", gridX: 1, gridY: 2)]).cellsBySubject
        )
        store.setSubjectPositionErrors = [
            CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: []),
            nil,
        ]
        store.setSubjectPositionHold.isOn = true
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 160, height: 0))
        let olderWrite = model.positions.lastWrite
        await store.setSubjectPositionHold.untilSuspended(1)
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 160, height: 0))
        let newerWrite = model.positions.lastWrite
        await store.setSubjectPositionHold.untilSuspended(2)
        // Settle the older write (fails) before the newer one (succeeds).
        store.setSubjectPositionHold.release()
        await olderWrite?.value
        store.setSubjectPositionHold.release()
        await newerWrite?.value
        #expect(model.displaySnapshot.subjects.first?.gridX == 9)
        #expect(model.displaySnapshot.subjects.first?.gridY == 2)
        #expect(store.subjectPositionsBySubject["s1"]?.gridX == 9)
    }

    @Test func successfulOlderDragIsConfirmedWhenNewerFails() async throws {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "A",
            description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s1"] = CatalogSubjectPosition(
            subjectID: "s1", gridX: 1, gridY: 2
        )
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: EvidenceGraphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s1", gridX: 1, gridY: 2)]).cellsBySubject
        )
        store.setSubjectPositionErrors = [
            nil,
            CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: []),
        ]
        store.setSubjectPositionHold.isOn = true
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 160, height: 0))
        let olderWrite = model.positions.lastWrite
        await store.setSubjectPositionHold.untilSuspended(1)
        _ = model.commitGroupDrag(anchor: "s1", delta: CGSize(width: 160, height: 0))
        let newerWrite = model.positions.lastWrite
        await store.setSubjectPositionHold.untilSuspended(2)
        // Settle the older write (succeeds) before the newer one (fails).
        store.setSubjectPositionHold.release()
        await olderWrite?.value
        store.setSubjectPositionHold.release()
        await newerWrite?.value
        #expect(model.displaySnapshot.subjects.first?.gridX == 5)
        #expect(model.displaySnapshot.subjects.first?.gridY == 2)
        #expect(store.subjectPositionsBySubject["s1"]?.gridX == 5)
    }

    @Test func noArtifactDisablesArmingAndComposerLocation() async {
        let store = makeStore()
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.canCite == false)
        model.toggle(.place(.person))
        #expect(model.tool == nil)
    }

    @Test func paletteOrderIsKindsThenConnectThenSelect() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        let order = EvidenceGraphTool.paletteOrder(kinds: model.paletteKinds)
        #expect(order == model.paletteKinds.map { EvidenceGraphTool.place($0) } + [.connect(origin: nil), .select])
        #expect(EvidenceGraphTool.connect(origin: "p1").paletteItem == .connect(origin: nil))
        #expect(EvidenceGraphTool.place(.event).paletteItem == .place(.event))
        #expect(EvidenceGraphTool.select.paletteItem == .select)
    }

    @Test func toggleSetsTheToolbarCursor() async {
        let model = makeModel(store: makeStore())
        await model.prepare()
        #expect(model.paletteCursor == nil)
        model.toggle(.place(.event))
        #expect(model.tool == .place(.event))
        #expect(model.paletteCursor == .place(.event))
        model.toggle(.place(.event))
        #expect(model.tool == nil)
        #expect(model.paletteCursor == .place(.event))

        model.toggle(.connect(origin: nil))
        #expect(model.paletteCursor == .connect(origin: nil))
        model.tool = .connect(origin: "p1")
        model.toggle(.connect(origin: nil))
        #expect(model.tool == nil)

        model.toggle(.select)
        #expect(model.tool == .select)
        #expect(model.paletteCursor == .select)
    }

    @Test func aToggleWithNoArtifactArmsNothing() async {
        let store = makeStore()
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let model = makeModel(store: store)
        await model.prepare()
        model.toggle(.place(.person))
        model.toggle(.connect(origin: nil))
        #expect(model.tool == nil)
        model.toggle(.select)
        #expect(model.tool == .select)
    }

    /// F-7: the toolbar's entry skips a disabled tool its cursor names, and what is spoken is that tool's label.
    @Test func theToolbarEntrySkipsADisabledToolAndSpeaksTheOneItLandsOn() async {
        let store = makeStore()
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let model = makeModel(store: store)
        await model.prepare()
        model.paletteCursor = .place(.person)
        #expect(model.isPaletteDisabled(.place(.person)))
        #expect(model.paletteEntry == .select)
        #expect(model.paletteEntry.map(model.spokenTool) == model.toolAccessibilityLabel(name: EvidenceGraphTool.select.title, armed: false))
    }

    @Test func aCiteToolIsDisabledWithoutCanCite() async {
        let store = makeStore()
        let model = makeModel(store: store)
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        await model.prepare()
        #expect(!model.canCite)
        for tool in [EvidenceGraphTool.place(.person), .connect(origin: nil)] {
            #expect(!model.isEnabled(tool))
            model.toggle(tool)
            #expect(model.tool == nil)
        }
        #expect(model.isEnabled(.select))
        model.toggle(.select)
        #expect(model.tool == .select)
    }

    @Test func canCiteNeedsALinkedArtifact() async {
        let store = makeStore()
        let model = makeModel(store: store)
        // No graph list value yet: unknown, so the tools stay usable.
        #expect(model.canCite)
        model.toggle(.place(.person))
        #expect(model.tool == .place(.person))

        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        await model.prepare()
        #expect(!model.canCite)
        #expect(model.tool == nil)

        // A loaded list without this graph cannot be cited either.
        model.session.setQueryValue(model.session.evidenceGraphsKey, value: [CatalogEvidenceGraph]())
        #expect(!model.canCite)
        model.session.setQueryValue(model.session.evidenceGraphsKey, value: [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: ["a"]
            ),
        ])
        #expect(model.canCite)

        #expect(L10n.string(L10n.EvidenceGraph.noArtifactTitle) == "No artifacts in this evidence graph")
        #expect(L10n.string(L10n.EvidenceGraph.noArtifactMessage)
            == "Citing needs an artifact linked to this evidence graph. Place tools, Connect, and Add property stay disabled until one is linked.")
        #expect(L10n.string(L10n.EvidenceGraph.noArtifactAction) == "Go to Source page")
    }

    @Test func graphReadFailureShowsAndReadsAgain() async {
        let store = makeStore()
        store.listSubjectsError = TestFailure()
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        #expect(handle?.status == .error)
        #expect(model.graphReadError != nil)

        store.listSubjectsError = nil
        model.readGraphAgain()
        let settled = await waitUntil { handle?.isSettled == true }
        #expect(settled)
        #expect(model.graphReadError == nil)
    }

    /// F-2: a failed positions read shows the callout and Try again rereads it.
    @Test func aFailedPositionsReadShowsTheCallout() async {
        let store = makeStore()
        store.listSubjectPositionsError = TestFailure()
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraphPositions(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<[String: CatalogGridCell]>? = model.session.queryHandle(key)
        #expect(model.graphReadError != nil)
        #expect(handle?.hasValue == false)

        store.listSubjectPositionsError = nil
        model.readGraphAgain()
        #expect(await waitUntil { handle?.isSettled == true })
        #expect(model.graphReadError == nil)
        #expect(handle?.hasValue == true)
    }

    @Test func readAgainShowsItIsReading() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        #expect(!model.isRereadingGraph)

        // A failed refetch keeps the stale rows beside the error.
        store.listSubjectsError = TestFailure()
        model.readGraphAgain()
        let failed = await waitUntil { handle?.status == .error && handle?.isFetching == false }
        #expect(failed)
        #expect(model.graphReadError != nil)
        #expect(!model.isRereadingGraph)

        model.readGraphAgain()
        #expect(model.isRereadingGraph)
        let failedAgain = await waitUntil { handle?.isFetching == false }
        #expect(failedAgain)
        #expect(!model.isRereadingGraph)
        #expect(model.graphReadError != nil)
        #expect(await waitUntil { model.graphReadFailureRevision >= 2 })
    }

    @Test func aFirstLoadRetryKeepsTheReadError() async {
        let store = makeStore()
        store.listSubjectsError = TestFailure()
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        #expect(model.graphReadError != nil)
        #expect(model.graphReadFailureRevision == 1)

        model.readGraphAgain()
        #expect(model.isRereadingGraph)
        #expect(model.graphReadError != nil)
        let failedAgain = await waitUntil { handle?.isReading == false }
        #expect(failedAgain)
        #expect(model.graphReadError != nil)
        #expect(model.graphReadFailureRevision == 2)
    }

    @Test func graphPresenceFollowsTheList() async {
        let store = makeStore()
        let model = makeModel(store: store)
        let session = model.session
        func isGone() -> Bool {
            if case .gone = session.evidenceGraphPresence(id: graphID) { return true }
            return false
        }
        func isUnknown() -> Bool {
            if case .unknown = session.evidenceGraphPresence(id: graphID) { return true }
            return false
        }

        // (a) No graph list handle yet.
        #expect(isUnknown())
        #expect(!model.graphIsGone)
        #expect(model.canCite)

        // (b) A settled list with the graph.
        await model.prepare()
        guard case .present(let graph) = session.evidenceGraphPresence(id: graphID) else {
            Issue.record("expected the graph to be present")
            return
        }
        #expect(model.canCite == graph.hasArtifact)

        // (c) A settled list without it.
        session.setQueryValue(session.evidenceGraphsKey, value: [CatalogEvidenceGraph]())
        #expect(isGone())
        #expect(model.graphIsGone)
        #expect(!model.canCite)

        // (e) Refetching: the list keeps its stale value, so the graph is not yet gone.
        session.invalidate(session.evidenceGraphsKey)
        let _: QueryHandle<[CatalogEvidenceGraph]> = session.query(session.evidenceGraphsKey)
        #expect(session.evidenceGraphsHandle?.isFetching == true)
        #expect(isUnknown())
        #expect(!model.graphIsGone)
        #expect(model.canCite)
    }

    @Test func aDeletedGraphLeavesWithANotice() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.goneNotice == nil)
        model.session.setQueryValue(model.session.evidenceGraphsKey, value: [CatalogEvidenceGraph]())
        #expect(model.goneNotice == L10n.string(L10n.EvidenceGraph.goneNotice))
    }

    @Test func graphPresenceIsUnknownWhenTheListFailed() async {
        let store = makeStore()
        store.listEvidenceGraphsError = TestFailure()
        let model = makeModel(store: store)
        await model.prepare()
        if case .unknown = model.session.evidenceGraphPresence(id: graphID) {} else {
            Issue.record("expected unknown after a failed list read")
        }
        #expect(!model.graphIsGone)
        #expect(model.canCite)
    }

    @Test func canvasNoticeOrder() async {
        // (a) A failed graph read outranks the placing and No-artifact notices.
        let failing = makeStore()
        failing.listSubjectsError = TestFailure()
        let failed = makeModel(store: failing)
        await failed.prepare()
        if case .readError = failed.canvasNotice {} else {
            Issue.record("expected the read error, got \(String(describing: failed.canvasNotice))")
        }

        // (b) A graph with no Artifact.
        let bare = makeStore()
        bare.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let noArtifact = makeModel(store: bare)
        await noArtifact.prepare()
        #expect(noArtifact.canvasNotice == .noArtifact)

        // (c) A graph with an Artifact, idle.
        let ok = makeModel(store: makeStore())
        await ok.prepare()
        #expect(ok.canvasNotice == nil)

        // (d) Armed.
        ok.tool = .place(.person)
        #expect(ok.canvasNotice == .placing(.person))

        // (e) The No-artifact callout outranks the placing banner.
        noArtifact.tool = .place(.person)
        #expect(noArtifact.canvasNotice == .noArtifact)

        // (f) A failed delete and a missing file, which the researcher just asked for, show ahead of the read error.
        await failed.deleteImpact.ask(kind: .subject, id: "s-1", ref: "CPR-1", title: "Alice") {
            throw TestFailure()
        }
        if case .deleteError = failed.canvasNotice {} else {
            Issue.record("expected the delete error, got \(String(describing: failed.canvasNotice))")
        }
        failed.deleteImpact.cancel()
        let opening = await fileModel(artifactIDs: ["a"], store: failing)
        opening.citations.openObject = { _, _ in .missing }
        await opening.citations.openShownFile()
        if case .fileOpenFailed = opening.canvasNotice {} else {
            Issue.record("expected the file-open-failed notice, got \(String(describing: opening.canvasNotice))")
        }
    }

    /// T-2 (AC-1.2): every Artifact the graph links is a row, with or without a file, and Open
    /// does nothing on one with no file.
    @Test func artifactRowsAreEveryLinkedArtifact() async {
        let store = makeStore()
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Jones", description: "",
                artifactIDs: ["P1", "P2", "P3"]
            ),
        ]
        let model = makeModel(store: store)
        await model.prepare()
        let source = CatalogSource(
            id: sourceID, ref: "SRC-1", sourceTypeID: "type-book", title: "Census", description: "",
            hasArtifact: true
        )
        model.session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: model.session.projectKey, sourceId: sourceID),
            value: CatalogSourceWorkspace(
                source: source, notes: [], metadata: [],
                artifacts: [
                    catalogFileArtifact("P1", sourceID: sourceID, label: "Page 1"),
                    catalogArtifact("P2", sourceID: sourceID, label: "Notes"),
                    catalogFileArtifact("P3", sourceID: sourceID, label: "Blank path", relPath: "   "),
                    catalogFileArtifact("P4", sourceID: sourceID, label: "Not linked"),
                ],
                credibility: nil
            )
        )
        #expect(model.citations.artifactRows.map(\.id) == ["P1", "P2", "P3"])
        #expect(model.citations.artifactRows.map { $0.openableRelPath != nil } == [true, false, false])

        let opener = SuspendedOpener()
        model.citations.openObject = { await opener.open($0, $1) }
        model.citations.selectArtifact("P2")
        await model.citations.openShownFile()
        #expect(opener.calls == 0)
        #expect(model.citations.fileOpenError == nil)
    }

    @Test func deleteUncitedSubjectSucceeds() async throws {
        let store = makeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID,
                ref: "SRC-1",
                sourceTypeID: "type-book",
                title: "Census",
                description: "",
                hasArtifact: true
            ),
        ]
        let subject = CatalogSubject(
            id: "s-uncited",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s-uncited"] = CatalogSubjectPosition(
            subjectID: "s-uncited",
            gridX: 0,
            gridY: 0
        )
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s-uncited", gridX: 0, gridY: 0)]).cellsBySubject
        )
        model.activateSubject(id: "s-uncited")
        await model.beginDelete(subjectID: "s-uncited")
        #expect(model.pendingImpact?.target.kind == "subject")
        #expect(model.pendingImpact?.target.ref == "CPR-1")
        #expect(model.pendingImpact?.target.title == "Alice")
        #expect(model.pendingImpact?.report.allowed == true)
        let ok = await model.confirmPendingImpact()
        #expect(ok)
        #expect(model.pendingImpact == nil)
        // F-9: the delete says so, once, naming the Subject's ref.
        let toasts = model.session.toasts.entries
        #expect(toasts.count == 1)
        #expect(toasts.first?.tone == .success)
        #expect(toasts.first?.title == L10n.string(L10n.EvidenceGraph.toastSubjectDeletedTitle))
        #expect(toasts.first?.message == L10n.EvidenceGraph.toastDeletedBody(ref: "CPR-1"))
        #expect(model.selection.ids.contains("s-uncited") == false)
        #expect(model.selection.activated == nil)
        #expect(store.subjectsByGraph[graphID]?.isEmpty == true)
        // Wait for the invalidated evidenceGraph query to finish reloading.
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(
            CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        )
        let reloaded = await waitUntil(timeout: .seconds(10)) { handle?.value?.subjects.isEmpty == true }
        #expect(reloaded)
        #expect(handle?.value?.subjects.isEmpty == true)
    }

    @Test func deleteUncitedBridgeRemovesCardAndProvisionalLink() async throws {
        let store = makeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID,
                ref: "SRC-1",
                sourceTypeID: "type-book",
                title: "Census",
                description: "",
                hasArtifact: true
            ),
        ]
        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        let event = CatalogSubject(
            id: "e1",
            ref: "CEV-1",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "Birth",
            description: ""
        )
        let bridge = CatalogSubject(
            id: "b1",
            ref: "CPA-1",
            sourceID: sourceID,
            subjectTypeID: "type-participation",
            label: "Witness",
            description: ""
        )
        store.subjectsByGraph[graphID] = [person, event, bridge]
        store.subjectPositionsBySubject["p1"] = CatalogSubjectPosition(
            subjectID: "p1", gridX: 0, gridY: 0
        )
        store.subjectPositionsBySubject["e1"] = CatalogSubjectPosition(
            subjectID: "e1", gridX: 4, gridY: 0
        )
        store.subjectPositionsBySubject["b1"] = CatalogSubjectPosition(
            subjectID: "b1", gridX: 2, gridY: 0
        )
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person, event, bridge]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "p1", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "e1", gridX: 4, gridY: 0),
                    CatalogSubjectPosition(subjectID: "b1", gridX: 2, gridY: 0),
                ]).cellsBySubject
        )
        await model.beginDelete(subjectID: "b1")
        #expect(model.pendingImpact?.report.allowed == true)
        #expect(model.pendingImpact?.target.ref == "CPA-1")
        let ok = await model.confirmPendingImpact()
        #expect(ok)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let reloaded = await waitUntil(timeout: .seconds(10)) {
            handle?.value?.subjects.contains { $0.id == "b1" } == false
        }
        #expect(reloaded)
        #expect(handle?.value?.subjects.contains { $0.id == "b1" } == false)
        #expect(handle?.value?.subjects.count == 2)
    }

    @Test func beginDeleteCitedEndpointPresentsNotice() async {
        let store = makeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID,
                ref: "SRC-1",
                sourceTypeID: "type-book",
                title: "Census",
                description: "",
                hasArtifact: true
            ),
        ]
        let person = CatalogSubject(
            id: "s-cited",
            ref: "CPR-2",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Bob",
            description: ""
        )
        let event = CatalogSubject(
            id: "e1",
            ref: "CEV-1",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "Birth",
            description: ""
        )
        let bridge = CatalogSubject(
            id: "b1",
            ref: "CPA-1",
            sourceID: sourceID,
            subjectTypeID: "type-participation",
            label: "",
            description: ""
        )
        store.subjectsByGraph[graphID] = [person, event, bridge]
        let edge = CatalogObservation(
            id: "obs-person",
            ref: "OBS-1",
            citationID: "cit-1",
            subjectID: "b1",
            propertyID: "prop-person",
            polarity: "positive",
            valueText: "Bob",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "s-cited",
            valueTermID: "",
            propertyKey: "person",
            propertyLabel: "Person",
            propertyValueType: "subject"
        )
        store.observationsByGraph[graphID] = [edge]
        store.edgeObservationIDs.insert(edge.id)
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person, event, bridge],
                observations: [edge]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "s-cited", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "e1", gridX: 4, gridY: 0),
                    CatalogSubjectPosition(subjectID: "b1", gridX: 2, gridY: 0),
                ]).cellsBySubject
        )
        await model.beginDelete(subjectID: "s-cited")
        #expect(model.pendingImpact?.report.allowed == false)
        #expect(model.pendingImpact?.report.groups.first?.via == "observations.value_subject_id")
        let ok = await model.confirmPendingImpact()
        #expect(!ok)
        #expect(store.subjectsByGraph[graphID]?.contains { $0.id == "s-cited" } == true)
        #expect(!store.recordedCalls.contains { $0.hasPrefix("deleteSubject") })
    }

    @Test func deleteFacetsOnlyBridgeReleasesEdges() async throws {
        let store = makeStore()
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID,
                ref: "SRC-1",
                sourceTypeID: "type-book",
                title: "Census",
                description: "",
                hasArtifact: true
            ),
        ]
        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        let event = CatalogSubject(
            id: "e1",
            ref: "CEV-1",
            sourceID: sourceID,
            subjectTypeID: "type-event",
            label: "Birth",
            description: ""
        )
        let bridge = CatalogSubject(
            id: "b1",
            ref: "CPA-1",
            sourceID: sourceID,
            subjectTypeID: "type-participation",
            label: "",
            description: ""
        )
        store.subjectsByGraph[graphID] = [person, event, bridge]
        store.subjectPositionsBySubject["p1"] = CatalogSubjectPosition(
            subjectID: "p1", gridX: 0, gridY: 0
        )
        store.subjectPositionsBySubject["e1"] = CatalogSubjectPosition(
            subjectID: "e1", gridX: 4, gridY: 0
        )
        store.subjectPositionsBySubject["b1"] = CatalogSubjectPosition(
            subjectID: "b1", gridX: 2, gridY: 0
        )
        let edges = [
            CatalogObservation(
                id: "obs-person",
                ref: "OBS-1",
                citationID: "cit-1",
                subjectID: "b1",
                propertyID: "prop-person",
                polarity: "positive",
                valueText: "Alice",
                valueInteger: nil,
                valueDateID: "",
                valueNameID: "",
                valueSubjectID: "p1",
                valueTermID: "",
                propertyKey: "person",
                propertyLabel: "Person",
                propertyValueType: "subject"
            ),
            CatalogObservation(
                id: "obs-event",
                ref: "OBS-2",
                citationID: "cit-1",
                subjectID: "b1",
                propertyID: "prop-event",
                polarity: "positive",
                valueText: "Birth",
                valueInteger: nil,
                valueDateID: "",
                valueNameID: "",
                valueSubjectID: "e1",
                valueTermID: "",
                propertyKey: "event",
                propertyLabel: "Event",
                propertyValueType: "subject"
            ),
            CatalogObservation(
                id: "obs-role",
                ref: "OBS-3",
                citationID: "cit-1",
                subjectID: "b1",
                propertyID: "prop-role",
                polarity: "positive",
                valueText: "Witness",
                valueInteger: nil,
                valueDateID: "",
                valueNameID: "",
                valueSubjectID: "",
                valueTermID: "term-witness",
                propertyKey: "role",
                propertyLabel: "Role",
                propertyValueType: "term"
            ),
        ]
        store.observationsByGraph[graphID] = edges
        store.edgeObservationIDs.formUnion(["obs-person", "obs-event"])
        let model = makeModel(store: store)
        await model.prepare()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person, event, bridge],
                observations: edges
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "p1", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "e1", gridX: 4, gridY: 0),
                    CatalogSubjectPosition(subjectID: "b1", gridX: 2, gridY: 0),
                ]).cellsBySubject
        )
        await model.beginDelete(subjectID: "b1")
        #expect(model.pendingImpact?.report.allowed == true)
        let ok = await model.confirmPendingImpact()
        #expect(ok)
        #expect(store.subjectsByGraph[graphID]?.contains { $0.id == "b1" } == false)
        #expect(store.subjectsByGraph[graphID]?.contains { $0.id == "p1" } == true)
        #expect(store.subjectsByGraph[graphID]?.contains { $0.id == "e1" } == true)
        #expect(store.observationsByGraph[graphID]?.isEmpty == true)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let reloaded = await waitUntil(timeout: .seconds(10)) {
            handle?.value?.subjects.contains { $0.id == "b1" } == false
        }
        #expect(reloaded)
        #expect(handle?.value?.subjects.contains { $0.id == "b1" } == false)
    }

    /// A model whose graph holds Alice (`s1`) and two rows, `obs-a` and `obs-b`, on one shared Citation.
    private func seedSharedCitationRows(
        _ store: FakeStore, extraObservations: [CatalogObservation] = []
    ) async -> EvidenceGraphModel {
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID,
                ref: "SRC-1",
                sourceTypeID: "type-book",
                title: "Census",
                description: "",
                hasArtifact: true
            ),
        ]
        store.artifactsBySource[sourceID] = [
            CatalogArtifact(
                id: "art-0",
                ref: "ART-0",
                sourceID: sourceID,
                fileID: "file-0",
                label: "Scan",
                description: "",
                file: nil
            ),
        ]
        let subject = CatalogSubject(
            id: "s1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        let obsA = CatalogObservation(
            id: "obs-a",
            ref: "OBS-A",
            citationID: "cit-shared",
            subjectID: "s1",
            propertyID: "p1",
            polarity: "positive",
            valueText: "A",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "occupation",
            propertyLabel: "Occupation",
            propertyValueType: "text"
        )
        let obsB = CatalogObservation(
            id: "obs-b",
            ref: "OBS-B",
            citationID: "cit-shared",
            subjectID: "s1",
            propertyID: "p2",
            polarity: "positive",
            valueText: "B",
            valueInteger: nil,
            valueDateID: "",
            valueNameID: "",
            valueSubjectID: "",
            valueTermID: "",
            propertyKey: "age",
            propertyLabel: "Age",
            propertyValueType: "integer"
        )
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.canCite)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [subject],
                observations: [obsA, obsB] + extraObservations
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s1", gridX: 0, gridY: 0)]).cellsBySubject
        )
        return model
    }

    /// T-4 (AC-4.1): Edit on a row the card no longer has opens nothing: no place, no open row.
    @Test func editThatCannotOpenGoesNowhere() async {
        let model = await seedSharedCitationRows(makeStore())
        let place = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-gone")
        )
        #expect(place == nil)
        #expect(model.entry.editingObservationID == nil)
    }

    /// D-6: an Edit on a row whose Property the catalog does not know goes nowhere, silently.
    @Test func editOfAnUnknownPropertyGoesNowhere() async {
        let unknown = CatalogObservation(
            id: "obs-x", ref: "OBS-X", citationID: "cit-shared", subjectID: "s1", propertyID: "prop-unknown",
            polarity: "positive", valueText: "X", valueInteger: nil, valueDateID: "", valueNameID: "",
            valueSubjectID: "", valueTermID: "", propertyKey: "unknown", propertyLabel: "Unknown",
            propertyValueType: "text"
        )
        let model = await seedSharedCitationRows(makeStore(), extraObservations: [unknown])
        let place = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-x")
        )
        #expect(place == nil)
        #expect(model.entry.editingObservationID == nil)
        #expect(model.session.toasts.cards.isEmpty)
    }

    /// T-5 (AC-2.1, D-7): a failed Properties read is the workspace's toast and the page's
    /// Empty state, not the graph's read error; a card Edit it refuses stays silent (D-6).
    @Test func aFailedPropertiesReadLeavesTheGraphsReadError() async {
        let store = makeStore()
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: EditFailure())
        let model = await seedSharedCitationRows(store)
        #expect(model.graphReadError == nil)
        #expect(model.canvasNotice == nil)
        #expect(model.unloadedLists == [.properties])
        #expect(!model.canConnect)
        #expect(model.session.toasts.cards == [sharedListsToast(.properties)])

        let place = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-a")
        )
        #expect(place == nil)
        #expect(model.entry.editingObservationID == nil)
        #expect(model.session.toasts.cards == [sharedListsToast(.properties)])

        // With the card gone, the refused Edit still says nothing.
        for entry in model.session.toasts.entries { model.session.toasts.dismiss(entry.id) }
        _ = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-a")
        )
        #expect(model.session.toasts.entries.isEmpty)
    }

    private func sharedListsToast(_ lists: WorkspaceSharedList...) -> ToastCard {
        ToastCard(
            .danger,
            L10n.Workspace.sharedListsFailedTitle(count: lists.count),
            L10n.Workspace.sharedListsFailedMessage(WorkspaceSharedList.names(lists), count: lists.count)
        )
    }

    /// T-6 (AC-2.2): the connect rules failing leaves the cards and disables Connect; the graph
    /// raises no toast of its own.
    @Test func connectRulesFailureDisablesConnect() async {
        let store = makeStore()
        store.listConnectRulesError = CoreInvokeError.failed(status: 1)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.unloadedLists.isEmpty)
        #expect(!model.canConnect)
        #expect(!model.isEnabled(.connect(origin: nil)))
        model.toggle(.connect(origin: nil))
        #expect(model.tool == nil)
        #expect(model.session.toasts.cards == [sharedListsToast(.connectRules)])
    }

    /// F-9: with the connect rules failed, the canvas says why Connect is unavailable, ahead of the
    /// No-artifact notice, and the notice leaves with the failure.
    @Test func aFailedConnectRulesReadShowsTheCanvasNotice() async {
        let store = makeStore()
        store.listConnectRulesError = CoreInvokeError.failed(status: 1)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.canvasNotice == .connectRulesNotLoaded)

        store.listConnectRulesError = nil
        let _: QueryHandle<[CatalogConnectRule]> = model.session.reread(CatalogQueryKey.connectRules(project: model.session.projectKey))
        await model.session.settleWrites()
        #expect(model.canvasNotice == nil)
    }

    /// F-11: the connect-rules notice ranks below an armed tool and No artifacts, so it never hides
    /// the armed banner's Cancel or the Source link.
    @Test func theConnectRulesNoticeYieldsToAnArmedToolAndNoArtifact() async {
        let store = makeStore()
        store.listConnectRulesError = CoreInvokeError.failed(status: 1)
        let model = makeModel(store: store)
        await model.prepare()
        model.tool = .place(.person)
        #expect(model.canvasNotice == .placing(.person))
        model.tool = nil
        #expect(model.canvasNotice == .connectRulesNotLoaded)

        let bare = makeStore()
        bare.listConnectRulesError = CoreInvokeError.failed(status: 1)
        bare.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let noArtifact = makeModel(store: bare)
        await noArtifact.prepare()
        #expect(noArtifact.canvasNotice == .noArtifact)
    }

    /// T-11 (AC-2.7, D-3): a retry of the Properties read after a failure reads as loading, not as an
    /// empty canvas; once it lands the cards draw.
    @Test func aRetriedPropertiesReadWaits() async {
        let store = makeStore()
        store.script.fail(CoreMethod.getPropertiesWorkspace, with: EditFailure())
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.unloadedLists == [.properties])
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(graphId: graphID, subjects: [CatalogSubject(
                id: "s1", ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID, label: "Alice", description: ""
            )]),
            cells: ["s1": CatalogGridCell(gridX: 0, gridY: 0)]
        )

        store.script.fail(CoreMethod.getPropertiesWorkspace, with: nil)
        let hold = store.script.hold(CoreMethod.getPropertiesWorkspace)
        hold.isOn = true
        let _: QueryHandle<PropertiesSnapshot> = model.session.query(
            CatalogQueryKey.propertiesWorkspace(project: model.session.projectKey)
        )
        await hold.untilSuspended(1)
        #expect(!model.session.evidenceGraphIsRead(graphID: graphID))
        #expect(model.unloadedLists.isEmpty)

        hold.isOn = false
        hold.release()
        await model.session.settleWrites()
        #expect(model.session.evidenceGraphIsRead(graphID: graphID))
        #expect(model.unloadedLists.isEmpty)
        #expect(model.displaySnapshot.subjects.count == 1)
    }

    @Test func escapeDisarmsConnect() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        model.toggle(.connect(origin: nil))
        #expect(model.tool == .connect(origin: nil))
        let effect = model.handleKey(.escape, paletteHasFocus: false)
        #expect(effect.handled)
        #expect(model.tool == nil)
    }

    @Test func arrowRequestsMoveOfSelectedSubject() {
        let store = makeStore()
        let model = makeModel(store: store)
        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        seedFields(model.session, store: store)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "p1", gridX: 2, gridY: 3)]).cellsBySubject
        )
        model.selectSubject(id: "p1")
        let effect = model.handleKey(.arrow(dx: 1, dy: 0), paletteHasFocus: false)
        #expect(effect.handled)
        #expect(effect.moves == [
            cellMove("p1", 2, 3, by: 1, 0),
        ])
    }

    @Test func cardActionRoutesEdit() {
        let store = makeStore()
        let model = makeModel(store: store)
        let person = CatalogSubject(
            id: "p1",
            ref: "CPR-1",
            sourceID: sourceID,
            subjectTypeID: personTypeID,
            label: "Alice",
            description: ""
        )
        seedFields(model.session, store: store)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [person]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "p1", gridX: 0, gridY: 0)]).cellsBySubject
        )
        let location = model.performCardAction(
            subjectID: "p1",
            actionID: EvidenceSubjectCard.editActionID
        )
        #expect(location == nil)
        #expect(model.sheet?.editingSubjectID == "p1")
    }

    // MARK: Promote (S9-04)

    private func promotableModel() async -> (FakeStore, EvidenceGraphModel) {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s-james", ref: "CPR-2AB91", sourceID: sourceID, subjectTypeID: personTypeID,
            label: "James Robins", description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s-james"] = CatalogSubjectPosition(subjectID: "s-james", gridX: 1, gridY: 1)
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [subject]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s-james", gridX: 1, gridY: 1)]).cellsBySubject
        )
        return (store, model)
    }

    /// Add property on a Subject card opens its row on the card. A tool, a selection elsewhere or an
    /// action that stays on the graph ends it; Promote leaves the graph, so it leaves the row to the leave check.
    @Test func addPropertyOpensTheRowAndStayingActionsCloseIt() async {
        let (store, model) = await promotableModel()
        store.recordedCalls = []
        store.script.resetCalls()
        #expect(model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.addPropertyActionID) == nil)
        #expect(model.entry.liveSubjectID == "s-james")
        #expect(model.selection.single == "s-james")
        #expect(store.recordedCalls.isEmpty && store.script.allCalls.isEmpty)

        model.toggle(.select)
        #expect(model.entry.liveSubjectID == nil)

        _ = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.addPropertyActionID)
        #expect(model.entry.liveSubjectID == "s-james")
        _ = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.promoteActionID)
        #expect(model.entry.liveSubjectID == "s-james")
        _ = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.editActionID)
        #expect(model.entry.liveSubjectID == nil)

        _ = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.addPropertyActionID)
        model.selectSubject(id: nil)
        #expect(model.entry.liveSubjectID == nil)
    }

    // MARK: Edit a saved row (S19-10)

    private struct EditFailure: Error {}

    /// John Hale (`s1`, and Mary Hale `s2` with no rows) with Occupation Farmer on Citation `x` (Artifact `a`, listed and selected),
    /// Residence "Hale farm" on Citation `z` (Artifact `b`, not listed) and a Birth date on `x`.
    private func editableModel(selectingCitation: Bool = true) async -> (FakeStore, EvidenceGraphModel) {
        let store = makeStore()
        let occupation = property("prop-occupation", "occupation", "Occupation", "text")
        let residence = property("prop-residence", "residence", "Residence", "text")
        let birth = property("prop-birth-date", "birth_date", "Birth date", "date")
        store.propertiesByProject[projectDir, default: []].append(contentsOf: [occupation, residence, birth])
        store.subjectTypePropertiesByType[personTypeID] = [occupation, residence, birth].enumerated().map {
            CatalogSubjectTypeProperty(property: $0.element, sortOrder: $0.offset, locked: false)
        }
        let x = citationRow("x", ref: "CIT-X")
        store.citationsByID["x"] = x.citation
        store.citationsByID["z"] = citationRow("z", ref: "CIT-Z", artifactID: "b").citation
        let model = await fileModel(artifactIDs: ["a", "b"], store: store)
        seedFields(model.session, store: store)
        if selectingCitation {
            model.session.setQueryValue(
                CatalogQueryKey.citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "a"),
                value: [x]
            )
            model.citations.selectCitation("x")
        }
        let subject = CatalogSubject(
            id: "s1", ref: "CPR-1", sourceID: sourceID, subjectTypeID: personTypeID, label: "John Hale", description: ""
        )
        let other = CatalogSubject(
            id: "s2", ref: "CPR-2", sourceID: sourceID, subjectTypeID: personTypeID, label: "Mary Hale", description: ""
        )
        func row(_ id: String, _ citationID: String, _ property: CatalogProperty, _ valueText: String) -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: citationID, subjectID: "s1", propertyID: property.id,
                polarity: "positive", valueText: valueText, valueInteger: nil, valueDateID: "", valueNameID: "",
                valueSubjectID: "", valueTermID: "", propertyKey: property.key, propertyLabel: property.label,
                propertyValueType: property.valueType
            )
        }
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: [subject, other],
                observations: [
                    row("obs-occupation", "x", occupation, "Farmer"),
                    row("obs-residence", "z", residence, "Hale farm"),
                    row("obs-birth", "x", birth, ""),
                ]
            ),
            cells: ([
                    CatalogSubjectPosition(subjectID: "s1", gridX: 0, gridY: 0),
                    CatalogSubjectPosition(subjectID: "s2", gridX: 1, gridY: 0),
                ]).cellsBySubject
        )
        return (store, model)
    }

    /// A text row's edit opens in place on the card; a date row opens its sheet over the graph, still on
    /// the card's Subject. A picture row goes to the composer.
    @Test func editPropertyOpensInPlaceOrInTheSheet() async {
        let (_, model) = await editableModel()
        let text = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")
        )
        #expect(text == nil)
        #expect(model.entry.editingObservationID == "obs-occupation")
        #expect(model.selection.single == "s1")

        let date = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-birth")
        )
        #expect(date == nil)
        #expect(model.entry.editingObservationID == "obs-birth")
        #expect(model.sheet?.rowValue?.kind == .date)
    }

    /// An edit asked while another card's row saves opens when that save ends, on its own Subject.
    @Test func anEditDuringAnotherCardsSaveOpensWhenTheSaveEnds() async {
        let (store, model) = await editableModel()
        let entry = model.entry
        _ = model.performCardAction(subjectID: "s2", actionID: EvidenceSubjectCard.addPropertyActionID)
        entry.choose(propertyID: "prop-occupation")
        entry.setText("Farm", number: false)
        let hold = store.script.hold(CoreMethod.addObservationsToCitation)
        hold.isOn = true
        let saving = Task { await entry.submit() }
        await hold.untilSuspended(1)
        let edit = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")
        )
        #expect(edit == nil)
        hold.release()
        _ = await saving.value
        #expect(entry.editingObservationID == "obs-occupation")
        #expect(model.selection.single == "s1")
    }

    /// A row's Citation on an Artifact whose Citations are not loaded is read by itself; no list is loaded for it.
    @Test func editingARowOnAnUnloadedArtifactReadsOnlyItsCitation() async {
        let (store, model) = await editableModel()
        #expect(model.entry.open(.edit(observationID: "obs-residence", subjectID: "s1")))
        await model.selectRowCitation(subjectID: "s1", observationID: "obs-residence")
        #expect(store.script.calls(CoreMethod.getCitation).count == 1)
        #expect(model.citations.memory.citationByArtifact["b"] == "z")
    }

    /// The Citations control follows the row being edited, onto another Artifact when its Citation is on one.
    @Test func editingSelectsTheRowsCitation() async {
        let (store, model) = await editableModel()
        func edit(_ observationID: String) async {
            #expect(model.entry.open(.edit(observationID: observationID, subjectID: "s1")))
            await model.selectRowCitation(subjectID: "s1", observationID: observationID)
        }
        // The selected Citation is on the shown Artifact: nothing is read and nothing changes.
        await edit("obs-occupation")
        #expect(store.script.calls(CoreMethod.getCitation).isEmpty)
        #expect(model.citations.memory.artifactID == "a")
        #expect(model.citations.memory.citationByArtifact["a"] == "x")

        // Artifact `b`'s Citations are not in the cache, so the Citation is read by itself. A failed
        // read leaves the selection where it was.
        store.listCitationsByArtifactError = EditFailure()
        store.script.fail(CoreMethod.getCitation, with: EditFailure())
        await edit("obs-residence")
        #expect(store.script.calls(CoreMethod.getCitation).count == 1)
        #expect(model.citations.memory.artifactID == "a")
        #expect(model.citations.memory.citationByArtifact["b"] == nil)

        // The Citation is read once, and its Artifact is shown with it selected.
        store.script.fail(CoreMethod.getCitation, with: nil)
        await edit("obs-residence")
        #expect(store.script.calls(CoreMethod.getCitation).count == 2)
        #expect(store.script.calls(CoreMethod.getCitation).last?.arguments(as: String.self) == "z")
        #expect(model.citations.memory.artifactID == "b")
        #expect(model.citations.memory.citationByArtifact["b"] == "z")

        // A row that closed before the read ended selects nothing.
        model.entry.close()
        await model.selectRowCitation(subjectID: "s1", observationID: "obs-occupation")
        #expect(model.citations.memory.artifactID == "b")
    }

    /// The card's Promote opens the Promote place (S9-11) and writes nothing.
    @Test func promoteActionReturnsThePromoteLocation() async {
        let (store, model) = await promotableModel()
        store.recordedCalls = []
        let location = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.promoteActionID)
        #expect(location?.section == .sources)
        #expect(location?.sourceSurface == .promote)
        #expect(location?.sourceId == sourceID)
        #expect(location?.subjectId == "s-james")
        #expect(location?.subjectTypeKey == "person")
        #expect(location?.ref == "CPR-2AB91")
        #expect(location?.title == "James Robins")
        #expect(location.flatMap(PromoteEntry.init(location:))?.kind == .person)
    }

    /// Promote all opens the same place with every subject expanded, including
    /// when the card itself is already filed.
    @Test func promoteAllOpensTheExpandedPromotePlace() async {
        let (_, model) = await promotableModel()
        let card = model.locations.promoteLocation(for: "s-james")
        let location = model.locations.promoteAllLocation()
        #expect(location?.promoteAll == true)
        #expect(location?.sourceSurface == .promote)
        #expect(location?.sourceId == sourceID)
        #expect(location?.subjectId == "s-james")
        #expect(location?.subjectTypeKey == "person")
        #expect(location != card)
        #expect(PromoteEntry(location: location!)?.mapAll == true)
        #expect(PromoteEntry(location: location!)?.identityKey == "promote|\(sourceID)|\(graphID)|all")
    }

    @Test func promoteAllOpensWhenEveryCardIsAlreadyFiled() async {
        let store = makeStore()
        let subject = CatalogSubject(
            id: "s-james", ref: "CPR-2AB91", sourceID: sourceID, subjectTypeID: personTypeID,
            label: "James Robins", description: ""
        )
        store.subjectsByGraph[graphID] = [subject]
        store.subjectPositionsBySubject["s-james"] = CatalogSubjectPosition(subjectID: "s-james", gridX: 1, gridY: 1)
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: EvidenceGraphRows(
                graphId: graphID,
                subjects: [subject],
                memberships: [
                    CatalogSubjectMembership(
                        subjectID: "s-james",
                        claimID: "claim-1",
                        entity: CatalogCanonicalEntity(id: "e-james", ref: "PER-7KD45", subjectTypeID: personTypeID, label: ""),
                        kind: "person"
                    ),
                ]
            ),
            cells: ([CatalogSubjectPosition(subjectID: "s-james", gridX: 1, gridY: 1)]).cellsBySubject
        )
        #expect(model.locations.promoteLocation(for: "s-james") == nil)
        let location = model.locations.promoteAllLocation()
        #expect(location?.promoteAll == true)
        #expect(location?.subjectId == "s-james")
    }

    /// Promote names the subject by its name Observation's form, falling back
    /// to the label, then the ref.
    @Test func promoteTitleUsesTheNameFormThenTheLabel() async {
        let (_, model) = await promotableModel()
        let base = CatalogSubject(
            id: "s-james", ref: "CPR-2AB91", sourceID: sourceID, subjectTypeID: personTypeID,
            label: "James Robins", description: ""
        )
        func name(_ id: String, form: String, polarity: String = "positive") -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: "c1", subjectID: "s-james", propertyID: "p-name",
                polarity: polarity, valueText: "", valueInteger: nil, valueDateID: "",
                valueNameID: "n-\(id)", nameForm: form, valueSubjectID: "", valueTermID: "",
                propertyKey: "name", propertyLabel: "Name", propertyValueType: "name"
            )
        }
        func title(label: String, observations: [CatalogObservation]) -> String? {
            var subject = base
            subject.label = label
            seedEvidenceGraph(
                model.session,
                graphID: graphID,
                rows: graphRows(
                    graphId: graphID,
                    subjects: [subject],
                    observations: observations
                ),
                cells: ([CatalogSubjectPosition(subjectID: "s-james", gridX: 1, gridY: 1)]).cellsBySubject
            )
            return model.locations.promoteLocation(for: "s-james")?.title
        }
        #expect(title(label: "James", observations: [name("o1", form: "James Henry Robins")]) == "James Henry Robins")
        #expect(title(label: "James", observations: [name("o1", form: "Not James", polarity: "negative")]) == "James")
        #expect(title(label: "James", observations: [name("o1", form: "  ")]) == "James")
        #expect(title(label: "James", observations: []) == "James")
        #expect(title(label: " ", observations: []) == "CPR-2AB91")
    }

    // MARK: Unpromote (S10-44)

    private func handleMembership(_ subjectID: String, ref: String, typeID: String, kind: String) -> CatalogSubjectMembership {
        CatalogSubjectMembership(
            subjectID: subjectID,
            claimID: "claim-\(subjectID)",
            entity: CatalogCanonicalEntity(id: "ent-\(subjectID)", ref: ref, subjectTypeID: typeID, label: ""),
            kind: kind
        )
    }

    private func edgeObservation(_ id: String, bridge: String, key: String, value: String) -> CatalogObservation {
        CatalogObservation(
            id: id, ref: "OBS-\(id)", citationID: "c-1", subjectID: bridge, propertyID: "p-\(key)",
            polarity: "positive", valueText: "", valueInteger: nil, valueDateID: "", valueNameID: "",
            valueSubjectID: value, valueTermID: "", propertyKey: key, propertyLabel: key,
            propertyValueType: "subject"
        )
    }

    /// The household of D-17: James, John, Mary, the 1881 census event; son-of
    /// (James-John), participation (James in the event), and spouse (John-Mary),
    /// every Subject filed, and the engine's preflight for James naming the son-of
    /// and participation bridges.
    private func householdModel() async -> (FakeStore, EvidenceGraphModel) {
        let store = makeStore()
        func subject(_ id: String, _ prefix: String, _ typeID: String, _ label: String, x: Int64, y: Int64) -> CatalogSubject {
            store.subjectPositionsBySubject[id] = CatalogSubjectPosition(subjectID: id, gridX: x, gridY: y)
            return CatalogSubject(
                id: id, ref: "\(prefix)-\(id)", sourceID: sourceID, subjectTypeID: typeID, label: label, description: ""
            )
        }
        let subjects = [
            subject("s-james", "CPR", personTypeID, "James Robins", x: 0, y: 0),
            subject("s-john", "CPR", personTypeID, "John Robins", x: 3, y: 0),
            subject("s-mary", "CPR", personTypeID, "Mary Smith", x: 6, y: 0),
            subject("s-census", "CEV", "type-event", "1881 census", x: 3, y: 3),
            subject("b1-sonof", "CRL", "type-relationship", "", x: 1, y: 1),
            subject("b2-part", "CPA", "type-participation", "", x: 1, y: 3),
            subject("b3-spouse", "CRL", "type-relationship", "", x: 4, y: 1),
        ]
        store.subjectsByGraph[graphID] = subjects
        let observations = [
            edgeObservation("e1", bridge: "b1-sonof", key: "person", value: "s-james"),
            edgeObservation("e2", bridge: "b1-sonof", key: "related_to", value: "s-john"),
            edgeObservation("e3", bridge: "b2-part", key: "person", value: "s-james"),
            edgeObservation("e4", bridge: "b2-part", key: "event", value: "s-census"),
            edgeObservation("e5", bridge: "b3-spouse", key: "person", value: "s-john"),
            edgeObservation("e6", bridge: "b3-spouse", key: "related_to", value: "s-mary"),
        ]
        store.observationsByGraph[graphID] = observations
        var memberships = [
            handleMembership("s-james", ref: "PER-4M2QX", typeID: personTypeID, kind: "person"),
            handleMembership("s-john", ref: "PER-7KD45", typeID: personTypeID, kind: "person"),
            handleMembership("s-mary", ref: "PER-9TT3B", typeID: personTypeID, kind: "person"),
            handleMembership("s-census", ref: "EVT-2WQ8C", typeID: "type-event", kind: "event"),
            handleMembership("b2-part", ref: "CPA-5RN7K", typeID: "type-participation", kind: "participation"),
            handleMembership("b3-spouse", ref: "REL-6HX2D", typeID: "type-relationship", kind: "relationship"),
        ]
        memberships.append(handleMembership("b1-sonof", ref: "REL-3AB91", typeID: "type-relationship", kind: "relationship"))
        store.unpromoteImpactBySubject["s-james"] = CatalogUnpromoteImpact(
            deletes: nil, unpromotedBridgeSubjectIDs: ["b1-sonof", "b2-part"]
        )
        for m in memberships { store.membershipBySubject[m.subjectID] = m }
        let model = makeModel(store: store)
        await model.prepare()
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: subjects,
                observations: observations,
                memberships: memberships
            ),
            cells: (subjects.compactMap { store.subjectPositionsBySubject[$0.id] }).cellsBySubject
        )
        return (store, model)
    }

    private var sonOfSentence: String {
        L10n.EvidenceGraph.bridgeSummaryRelationshipFallback(person: "James Robins", related: "John Robins")
    }

    private var participationSentence: String {
        L10n.EvidenceGraph.bridgeSummaryParticipationFallback(person: "James Robins", event: "1881 census")
    }

    private func placedSubject(_ model: EvidenceGraphModel, _ id: String) -> EvidenceGraphPlacedSubject? {
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let snapshot = EvidenceGraphSnapshot.build(
            rows: handle?.value ?? EvidenceGraphRows(graphId: graphID),
            types: model.session.queryHandle(CatalogQueryKey.propertiesWorkspace(project: model.session.projectKey)).flatMap { (h: QueryHandle<PropertiesSnapshot>) in h.value?.types } ?? [],
            rules: CatalogConnectRule.productMatrix
        )
        return snapshot.subjects.first { $0.id == id }
    }

    @Test func unpromoteActionOpensConfirmNamingBridges() async {
        let (store, model) = await householdModel()
        store.recordedCalls = []
        let location = model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.unpromoteActionID)
        #expect(location == nil)
        #expect(!store.recordedCalls.contains { $0.hasPrefix("unpromoteSubject") })
        let opened = await waitUntil(timeout: .seconds(5)) { model.unpromote.pending != nil }
        #expect(opened)
        #expect(model.unpromote.pending?.name == "James Robins")
        #expect(model.unpromote.pending?.connections == .listed([sonOfSentence, participationSentence]))
        #expect(model.unpromote.pending?.error == nil)
    }

    @Test func unpromoteWithNoBridgesHasEmptyDetail() async throws {
        let (store, model) = await promotableModel()
        _ = store.seedPromotion(projectDir: projectDir, subjectID: "s-james")
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let loaded = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            return handle?.value?.memberships.first?.subjectID == "s-james"
        }
        #expect(loaded)
        await model.beginUnpromote(subjectID: "s-james")
        #expect(model.unpromote.pending?.connections == .listed([]))

        let (_, unfiled) = await promotableModel()
        await unfiled.beginUnpromote(subjectID: "s-james")
        #expect(unfiled.unpromote.pending == nil)
    }

    @Test func confirmUnpromoteRefreshesToPromote() async {
        let (store, model) = await householdModel()
        await model.beginUnpromote(subjectID: "s-james")
        model.unpromote.cancel()
        #expect(!store.recordedCalls.contains { $0.hasPrefix("unpromoteSubject") })

        await model.beginUnpromote(subjectID: "s-james")
        let removed = ["s-james", "b1-sonof", "b2-part"].compactMap { store.membershipBySubject[$0]?.entity.id }
        store.nextWriteEffects = CatalogWriteEffects(
            handles: removed, evidenceGraphs: [graphID], handleScopes: removed
        )
        _ = await model.unpromote.confirm(session: model.session, userID: "user-1")
        #expect(store.recordedCalls.contains("unpromoteSubject id=s-james"))
        #expect(model.unpromote.pending == nil)
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let refreshed = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            let ids = Set(handle?.value?.memberships.map(\.subjectID) ?? [])
            return !ids.contains("s-james")
        }
        #expect(refreshed)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let ids = Set(handle?.value?.memberships.map(\.subjectID) ?? [])
        #expect(ids == ["s-john", "s-mary", "s-census", "b3-spouse"])
    }

    @Test func fakeUnpromoteReportsTheEnginesEffects() async throws {
        let (store, _) = await householdModel()
        let removed = ["s-james", "b1-sonof", "b2-part"].compactMap { store.membershipBySubject[$0]?.entity.id }
        #expect(removed.count == 3)
        store.sourcesByProject[projectDir] = [
            CatalogSource(
                id: sourceID, ref: "SRC-1", sourceTypeID: "type-book", title: "Household", description: "",
                hasArtifact: true
            ),
        ]
        let before = store.sourcesByProject
        let scripted = CatalogWriteEffects(handles: removed, evidenceGraphs: [graphID], handleScopes: removed)
        store.nextWriteEffects = scripted
        let effects = try await store.unpromoteSubject(projectDir: projectDir, userID: "user-1", subjectID: "s-james")
        #expect(effects == scripted)
        #expect(store.sourcesByProject == before)
    }

    @Test func unpromoteFailureStaysInConfirm() async {
        let (store, model) = await householdModel()
        let failure = CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: [])
        store.unpromoteSubjectError = failure
        await model.beginUnpromote(subjectID: "s-james")
        _ = await model.unpromote.confirm(session: model.session, userID: "user-1")
        #expect(model.unpromote.pending != nil)
        #expect(model.unpromote.pending?.error == L10n.Errors.message(for: failure))
        #expect(!model.unpromote.isBusy)
        await model.beginUnpromote(subjectID: "s-james")
        #expect(model.unpromote.pending?.error == nil)
    }

    @Test func unpromoteLastRecordNamesTheDeletedHandle() async {
        let (store, model) = await householdModel()
        let group = CatalogDeleteImpactGroup(
            via: DeleteImpactCascadeVia.deletesHandles.wire,
            kind: "canonical_entity",
            total: 1,
            listed: [
                CatalogDeleteImpactListed(
                    id: "ent-s-james", ref: "PER-7KD45", title: "PER-7KD45",
                    location: WorkspaceLocation(section: .persons, entityId: "ent-s-james")
                ),
            ]
        )
        store.unpromoteImpactBySubject["s-james"] = CatalogUnpromoteImpact(
            deletes: group, unpromotedBridgeSubjectIDs: []
        )
        await model.beginUnpromote(subjectID: "s-james")
        #expect(model.unpromote.pending?.deletedHandles?.listed.first?.ref == "PER-7KD45")
        #expect(model.unpromote.pending?.kind == .person)
        #expect(model.unpromote.pending?.error == nil)
        #expect(model.unpromote.pending?.message == L10n.Unpromote.confirmMessageDeletes(kind: .person, handle: "PER-7KD45"))
    }

    @Test func unpromotePreflightFailureStaysInTheConfirm() async {
        let (store, model) = await householdModel()
        store.getUnpromoteImpactError = CoreInvokeError.coded(status: 1, code: "internal.unknown", kind: .internal, params: [])
        await model.beginUnpromote(subjectID: "s-james")
        #expect(model.unpromote.pending != nil)
        #expect(model.unpromote.pending?.deletedHandles == nil)
        #expect(model.unpromote.pending?.impactCheckFailed == true)
        #expect(model.unpromote.pending?.connections == .unlisted)
        #expect(model.unpromote.pending?.confirmTone == .danger)
        #expect(model.unpromote.pending?.error != nil)
        store.getUnpromoteImpactError = nil
        _ = await model.unpromote.confirm(session: model.session, userID: "user-1")
        #expect(store.recordedCalls.contains("unpromoteSubject id=s-james"))
    }

    /// Files s-james the way the Promote place does: write, then apply the Done's effects.
    private func promoteJames(_ store: FakeStore, _ model: EvidenceGraphModel) async throws {
        _ = store.seedPromotion(projectDir: projectDir, subjectID: "s-james", pageSection: .persons)
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
    }

    /// A promoted person's membership row opens its Person page (S9-09 stub)
    /// and shows the handle's auto-reconciled name.
    @Test func promotedPersonOpensItsPageAndShowsItsName() async {
        let (store, model) = await promotableModel()
        #expect(model.locations.openHandle(subjectID: "s-james") == nil)
        try? await promoteJames(store, model)
        // The summary Go would send with the membership: the Person named James Robins.
        let james = store.membershipBySubject["s-james"]
        store.membershipBySubject["s-james"]?.summary = james.map {
            .person(CatalogPersonSummary(
                entity: $0.entity,
                name: CatalogNameValue(
                    form: "James Robins",
                    parts: [CatalogNameValuePart(value: "James", type: "given"), CatalogNameValuePart(value: "Robins", type: "surname")]
                ),
                nameValueCount: 1, titleSource: .name
            ))
        }
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let loaded = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            return handle?.value?.memberships.first?.summary != nil
        }
        #expect(loaded)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let membership = handle?.value?.memberships.first
        #expect(membership.flatMap { ConclusionSummaryDisplay.namedTitle(membership: $0)?.text } == "James Robins")

        let location = model.locations.openHandle(subjectID: "s-james")
        #expect(location?.section == .persons)
        #expect(location?.entityId == membership?.entity.id)
        #expect(location?.ref == membership?.entity.ref)
        #expect(location?.title == "James Robins")
    }

    /// A promoted Event opens its page. A promoted Place opens its page. An unpromoted card does not.
    @Test func promotedEventOpensItsPage() async throws {
        let store = makeStore()
        let event = CatalogSubject(
            id: "s-fire", ref: "CEV-1", sourceID: sourceID, subjectTypeID: "type-event",
            label: "Fire at York", description: ""
        )
        let place = CatalogSubject(
            id: "s-york", ref: "CPL-1", sourceID: sourceID, subjectTypeID: "type-place",
            label: "York", description: ""
        )
        store.subjectsByGraph[graphID] = [event, place]
        store.subjectPositionsBySubject["s-fire"] = CatalogSubjectPosition(subjectID: "s-fire", gridX: 1, gridY: 1)
        store.subjectPositionsBySubject["s-york"] = CatalogSubjectPosition(subjectID: "s-york", gridX: 4, gridY: 1)
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.locations.openHandle(subjectID: "s-fire") == nil)

        store.seedPromotion(projectDir: projectDir, subjectID: "s-fire", pageSection: .events)
        store.seedPromotion(projectDir: projectDir, subjectID: "s-york", pageSection: .places)
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let loaded = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            return handle?.value?.memberships.contains { $0.subjectID == "s-fire" && $0.kind == "event" } == true
        }
        #expect(loaded)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let membership = handle?.value?.memberships.first { $0.subjectID == "s-fire" }
        let location = model.locations.openHandle(subjectID: "s-fire")
        #expect(location?.section == .events)
        #expect(location?.entityId == membership?.entity.id)
        #expect(location?.title == "Fire at York")
        let york = handle?.value?.memberships.first { $0.subjectID == "s-york" }
        let yorkPage = model.locations.openHandle(subjectID: "s-york")
        #expect(yorkPage?.section == .places)
        #expect(yorkPage?.entityId == york?.entity.id)
        #expect(yorkPage?.title == "York")
    }

    /// The page is the engine's location; its title is the handle's, else the card's name. A
    /// membership with no location opens nothing.
    @Test func openHandleReadsTheEngineLocation() async {
        let store = makeStore()
        let event = CatalogSubject(
            id: "s-fire", ref: "CEV-1", sourceID: sourceID, subjectTypeID: "type-event",
            label: "Fire at York", description: ""
        )
        let bare = CatalogSubject(
            id: "s-bare", ref: "CEV-2", sourceID: sourceID, subjectTypeID: "type-event",
            label: "Flood", description: ""
        )
        store.subjectsByGraph[graphID] = [event, bare]
        store.subjectPositionsBySubject["s-fire"] = CatalogSubjectPosition(subjectID: "s-fire", gridX: 1, gridY: 1)
        store.subjectPositionsBySubject["s-bare"] = CatalogSubjectPosition(subjectID: "s-bare", gridX: 4, gridY: 1)
        let model = makeModel(store: store)
        await model.prepare()

        let fire = store.seedPromotion(projectDir: projectDir, subjectID: "s-fire", pageSection: .events)
        store.seedPromotion(projectDir: projectDir, subjectID: "s-bare")
        store.membershipBySubject["s-fire"]?.summary = .event(CatalogEventSummary(
            entity: fire.entity,
            title: CatalogEventTitle(rule: .recordedName, recordedName: "The Great Fire", label: "Fire at York"),
            titleSource: .name
        ))
        model.session.apply(CatalogWriteEffects(evidenceGraphs: [graphID]))
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let loaded = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            return handle?.value?.memberships.count == 2
        }
        #expect(loaded)
        let location = model.locations.openHandle(subjectID: "s-fire")
        #expect(location?.section == .events)
        #expect(location?.entityId == fire.entity.id)
        #expect(location?.ref == fire.entity.ref)
        #expect(location?.title == "The Great Fire")
        #expect(model.locations.openHandle(subjectID: "s-bare") == nil)
    }

    @Test func promotedCardShowsMembershipAndNoLongerOffersPromote() async throws {
        let (store, model) = await promotableModel()
        try await promoteJames(store, model)
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        let reloaded = await waitUntil(timeout: .seconds(5)) {
            let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
            return handle?.value?.memberships.first?.subjectID == "s-james"
        }
        #expect(reloaded)
        let handle: QueryHandle<EvidenceGraphRows>? = model.session.queryHandle(key)
        let snapshot = EvidenceGraphSnapshot.build(
            rows: handle?.value ?? EvidenceGraphRows(graphId: graphID),
            types: store.subjectTypesByProject[projectDir] ?? [],
            rules: []
        )
        let card = snapshot.subjects.first { $0.id == "s-james" }
        #expect(card?.membership?.entity.ref.hasPrefix("PER-") == true)
        let ids = card.map { EvidenceSubjectCard.actionTargets(for: $0, availability: .ready, layout: restingHitMap($0)).map(\.id) } ?? []
        #expect(ids.contains(EvidenceSubjectCard.openHandleActionID))
        // Promote is not offered again.
        #expect(model.locations.promoteLocation(for: "s-james") == nil)
    }

    @Test func openHandleHasNoPageYet() async {
        let (_, model) = await promotableModel()
        #expect(model.performCardAction(subjectID: "s-james", actionID: EvidenceSubjectCard.openHandleActionID) == nil)
    }

    // MARK: Open a file (S10-20)

    @Test func linkedListsEveryArtifact() {
        let artifacts = [
            catalogFileArtifact("a", ref: "ART-AAAA", sourceID: sourceID, label: "Page 1"),
            catalogFileArtifact("b", sourceID: sourceID, label: "Page 2"),
            catalogArtifact("c", ref: "ART-C", sourceID: sourceID, label: "Loose note", fileID: "file-c"),
            catalogFileArtifact("d", ref: "ART-7Q2KD", sourceID: sourceID, label: ""),
            catalogFileArtifact("e", sourceID: sourceID, label: "No file id", fileID: ""),
            catalogFileArtifact("f", sourceID: sourceID, label: "Blank path", relPath: "   "),
        ]
        let rows = EvidenceGraphArtifacts.linked(artifacts, coverArtifactID: "a")
        #expect(rows.map(\.id) == ["a", "b", "c", "d", "e", "f"])
        #expect(rows.last?.artifact.displayTitle == "Blank path")
        #expect(rows[3].artifact.displayTitle == "ART-7Q2KD")
        #expect(rows.map(\.artifact.hasDisplayLabel) == [true, true, true, false, true, true])
        #expect(rows.map(\.isCover) == [true, false, false, false, false, false])
        #expect(rows.map { $0.openableRelPath != nil } == [true, true, false, true, false, false])
    }

    /// D-10: the one default-Artifact rule, the composer's: the selected one when listed, else
    /// the most-cited, the cover on a tie, then the first with a file, then the first.
    @Test func defaultIDIsTheMostCitedThenTheCoverThenTheFirstWithAFile() {
        let rows = EvidenceGraphArtifacts.linked(
            [
                catalogArtifact("a", sourceID: sourceID, label: "Notes"),
                catalogFileArtifact("b", sourceID: sourceID),
                catalogFileArtifact("c", sourceID: sourceID),
            ],
            coverArtifactID: "c"
        )
        #expect(EvidenceGraphArtifacts.defaultID(in: rows, citationCounts: [:], selectedID: "b") == "b")
        #expect(EvidenceGraphArtifacts.defaultID(in: rows, citationCounts: [:], selectedID: "gone") == "c")
        #expect(EvidenceGraphArtifacts.defaultID(in: rows, citationCounts: ["a": 2, "b": 1], selectedID: nil) == "a")
        #expect(EvidenceGraphArtifacts.defaultID(in: rows, citationCounts: ["a": 1, "b": 1, "c": 1], selectedID: nil) == "c")
        let uncovered = EvidenceGraphArtifacts.linked(
            [catalogArtifact("a", sourceID: sourceID), catalogFileArtifact("b", sourceID: sourceID)],
            coverArtifactID: nil
        )
        #expect(EvidenceGraphArtifacts.defaultID(in: uncovered, citationCounts: [:], selectedID: nil) == "b")
        #expect(EvidenceGraphArtifacts.defaultID(in: [], citationCounts: [:], selectedID: nil) == nil)
    }

    @Test func fileKindTokenAndMissingCopy() {
        #expect(EvidenceGraphArtifacts.kindToken(mediaType: "image/jpeg") == "JPEG")
        #expect(EvidenceGraphArtifacts.kindToken(mediaType: "application/pdf")
            == L10n.string(L10n.EvidenceGraph.artifactKindPDF))
        #expect(EvidenceGraphArtifacts.kindToken(mediaType: "text/plain")
            == L10n.string(L10n.EvidenceGraph.artifactKindUnknown))
        #expect(
            L10n.EvidenceGraph.fileNotFoundMessage(name: "Page 7", filename: "1881-peel-n-p7.jpg")
                == "Page 7 points at 1881-peel-n-p7.jpg, which is no longer where Provenencia stored it."
        )
    }

    @Test func shownArtifactFallsBackAndSelectArtifactClearsTheError() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let source = CatalogSource(
            id: sourceID,
            ref: "SRC-1",
            sourceTypeID: "type-book",
            title: "Census",
            description: "",
            coverMode: "artifact",
            primaryArtifactID: "a",
            hasArtifact: true
        )
        model.session.setQueryValue(
            CatalogQueryKey.sourcesList(project: model.session.projectKey),
            value: [source]
        )
        model.session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: model.session.projectKey, sourceId: sourceID),
            value: CatalogSourceWorkspace(
                source: source,
                notes: [],
                metadata: [],
                artifacts: [
                    catalogFileArtifact("b", sourceID: sourceID, label: "Page 2"),
                    catalogFileArtifact("a", sourceID: sourceID, label: "Page 1"),
                    catalogArtifact("c", ref: "ART-C", sourceID: sourceID, label: "Loose note", fileID: "file-c"),
                ],
                credibility: nil
            )
        )
        #expect(model.citations.artifactRows.map(\.id) == ["b", "a", "c"])
        #expect(model.citations.shownArtifactID == "a")
        model.citations.selectArtifact("missing")
        #expect(model.citations.shownArtifactID == "a")
        model.citations.selectArtifact("b")
        #expect(model.citations.shownArtifactID == "b")
        #expect(model.citations.citationCount(for: "b") == 0)
    }

    /// A model whose Source has the given file-bearing Artifacts. The project folder does
    /// not exist, so every object is missing from disk.
    private func fileModel(
        artifactIDs: [String],
        relPath: String? = nil,
        store: FakeStore? = nil
    ) async -> EvidenceGraphModel {
        let store = store ?? makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        let source = CatalogSource(
            id: sourceID,
            ref: "SRC-1",
            sourceTypeID: "type-book",
            title: "Census",
            description: "",
            coverMode: "artifact",
            primaryArtifactID: artifactIDs.first ?? "",
            hasArtifact: true
        )
        model.session.setQueryValue(
            CatalogQueryKey.sourcesList(project: model.session.projectKey),
            value: [source]
        )
        model.session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: model.session.projectKey, sourceId: sourceID),
            value: CatalogSourceWorkspace(
                source: source,
                notes: [],
                metadata: [],
                artifacts: artifactIDs.map {
                    catalogFileArtifact($0, sourceID: sourceID, label: "Page \($0)", relPath: relPath)
                },
                credibility: nil
            )
        )
        return model
    }

    // MARK: Delete Citation (S19-07)

    private func citationRow(
        _ id: String, ref: String, label: String = "", artifactID: String = "a"
    ) -> CatalogListedCitation {
        CatalogListedCitation(
            citation: CatalogCitation(
                id: id, ref: ref, artifactID: artifactID, locatorJSON: "{}", transcription: "text",
                description: label, transcriptionUncertain: false, transcriptionNote: ""
            ),
            observationCount: 0
        )
    }

    /// A model on Artifact `a` listing Citations `x` and `y`, `x` selected.
    private func citationsModel(store: FakeStore, yLabel: String) async -> EvidenceGraphModel {
        let x = citationRow("x", ref: "CIT-X", label: "Census")
        let y = citationRow("y", ref: "CIT-Y", label: yLabel)
        store.citationsByID["x"] = x.citation
        store.citationsByID["y"] = y.citation
        let model = await fileModel(artifactIDs: ["a"], store: store)
        model.session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "a"),
            value: [x, y]
        )
        model.citations.selectCitation("x")
        return model
    }

    /// T-15 (AC-2.6): Delete Citation… presents the Citation's impact and leaves the selection.
    @Test func beginDeleteCitationPresentsItsImpact() async {
        let store = makeStore()
        let model = await citationsModel(store: store, yLabel: "Hale household")
        await model.beginDeleteCitation("y")
        #expect(model.pendingImpact?.target.kind == "citation")
        #expect(model.pendingImpact?.target.id == "y")
        #expect(model.pendingImpact?.target.ref == "CIT-Y")
        #expect(model.pendingImpact?.target.title == "Hale household")
        #expect(model.citations.memory.citationByArtifact["a"] == "x")

        let untitled = await citationsModel(store: makeStore(), yLabel: "")
        await untitled.beginDeleteCitation("y")
        #expect(untitled.pendingImpact?.target.title == L10n.string(L10n.CitationComposer.untitledCitation))

        // A Citation the control does not list presents nothing.
        let none = await citationsModel(store: makeStore(), yLabel: "Hale")
        await none.beginDeleteCitation("gone")
        #expect(none.pendingImpact == nil)
    }

    /// T-16 (D-10, AC-2.7): confirming deletes the Citation, not a Subject.
    @Test func confirmDeletesTheCitationNotASubject() async {
        let store = makeStore()
        let model = await citationsModel(store: store, yLabel: "Hale")
        await model.beginDeleteCitation("y")
        let ok = await model.confirmPendingImpact()
        #expect(ok)
        #expect(model.pendingImpact == nil)
        // F-9: the delete says so, once, naming the Citation's ref.
        let toasts = model.session.toasts.entries
        #expect(toasts.count == 1)
        #expect(toasts.first?.tone == .success)
        #expect(toasts.first?.title == L10n.string(L10n.EvidenceGraph.toastCitationDeletedTitle))
        #expect(toasts.first?.message == L10n.EvidenceGraph.toastDeletedBody(ref: "CIT-Y"))
        #expect(store.recordedCalls.contains("deleteCitation id=y"))
        #expect(store.recordedCalls.contains { $0.hasPrefix("deleteSubject") } == false)
        #expect(store.citationsByID["y"] == nil)
        #expect(store.citationsByID["x"] != nil)
    }

    // MARK: Row menu and Delete (S19-13)

    private func secondaryClick(_ item: String?, _ action: String?) -> GraphCanvasSecondaryClick {
        GraphCanvasSecondaryClick(itemID: item, actionID: action, viewPoint: CGPoint(x: 12, y: 34))
    }

    /// `editableModel()` with a Location bridge `b2` on the graph: its `role` row is an extra row, its
    /// `event` row is a sentence key.
    private func bridgeRowModel() async -> (FakeStore, EvidenceGraphModel) {
        let (store, model) = await editableModel()
        func row(_ id: String, _ key: String) -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: "x", subjectID: "b2", propertyID: "prop-\(key)",
                polarity: "positive", valueText: "Farmer", valueInteger: nil, valueDateID: "", valueNameID: "",
                valueSubjectID: "", valueTermID: "", propertyKey: key, propertyLabel: key.capitalized,
                propertyValueType: "text"
            )
        }
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.subjects.append(CatalogSubject(
            id: "b2", ref: "LOC-2", sourceID: sourceID, subjectTypeID: "type-location", label: "At home", description: ""
        ))
        placeCard(model, "b2", 2, 0)
        rows.observations += [row("obs-role", "role"), row("obs-event", "event")]
        model.session.setQueryValue(key, value: rows)
        return (store, model)
    }

    /// T-4 (D-2, AC-1.1, AC-1.3, AC-1.4): a menu opens on a saved row only, and any other click closes it.
    @Test func rowMenuOpensOnlyOnASavedRow() async {
        let (_, model) = await bridgeRowModel()
        let rowAction = EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")
        model.openRowMenu(secondaryClick("s1", rowAction))
        #expect(model.rowMenu == EvidenceRowMenu(subjectID: "s1", target: .row(observationID: "obs-occupation"), origin: CGPoint(x: 12, y: 34)))

        for action in [
            EvidenceSubjectCard.editActionID, EvidenceSubjectCard.addPropertyActionID,
            EvidenceBridgeCard.deleteActionID, nil,
        ] {
            model.openRowMenu(secondaryClick("s1", rowAction))
            #expect(model.rowMenu != nil)
            model.openRowMenu(secondaryClick("s1", action))
            #expect(model.rowMenu == nil)
        }
        model.openRowMenu(secondaryClick(nil, nil))
        #expect(model.rowMenu == nil)
        // A row the card does not hold, or one on another card.
        model.openRowMenu(secondaryClick("s2", rowAction))
        #expect(model.rowMenu == nil)

        // A bridge's extra row opens one; its sentence's row does not.
        model.openRowMenu(secondaryClick("b2", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-role")))
        #expect(model.rowMenu?.subjectID == "b2")
        #expect(model.rowMenu?.target == .row(observationID: "obs-role"))
        model.openRowMenu(secondaryClick("b2", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-event")))
        #expect(model.rowMenu == nil)
    }

    /// T-8 (D-11): the menu rule the right-click and VoiceOver's row actions share.
    @Test func menuTargetMatchesTheRightClickRule() async {
        let (_, model) = await bridgeRowModel()
        let row = EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")
        #expect(model.menuTarget(subjectID: "s1", actionID: row) == .row(observationID: "obs-occupation"))
        #expect(model.menuTarget(subjectID: "s2", actionID: row) == nil)
        #expect(model.menuTarget(subjectID: "s1", actionID: EvidenceSubjectCard.editActionID) == nil)
        #expect(model.menuTarget(subjectID: "b2", actionID: EvidenceBridgeCard.sentenceActionID) == .sentence(editsTerm: false))
        #expect(model.menuTarget(subjectID: "s1", actionID: EvidenceBridgeCard.sentenceActionID) == nil)

        // The row open for editing has none.
        let (_, editing) = await editableModel()
        #expect(editing.entry.open(.edit(observationID: "obs-occupation", subjectID: "s1")))
        #expect(editing.menuTarget(subjectID: "s1", actionID: row) == nil)
        #expect(editing.menuTarget(
            subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-residence")
        ) == .row(observationID: "obs-residence"))
    }

    /// T-9 (D-9): a connection's parts are named, and its sentence is spoken only with rows of its own.
    @Test func aBridgesPartsDeclareTheirSpokenNames() async throws {
        let (_, model) = await bridgeRowModel()
        let snapshot = try #require(model.currentSnapshot())
        let placed = try #require(snapshot.bridge(id: "b2"))
        let text = EvidenceGraphText(snapshot: snapshot)
        let parts = EvidenceBridgeCard.parts(for: placed, availability: .ready)
        #expect(parts.map(\.name) == [.sentence, .row(observationID: "obs-role"), .addProperty, .delete])
        let spoken = parts.compactMap {
            $0.isSpoken ? text.spoken($0, cardID: "b2", layout: restingHitMap(placed, in: snapshot)) : nil
        }
        #expect(spoken.contains(L10n.string(L10n.EvidenceGraph.addProperty)))
        #expect(spoken.contains(text[bridge: placed, in: snapshot].deleteActionName))
        #expect(spoken.first == text[bridge: placed, in: snapshot].accessibilityLabel)
        // Its item actions are Add property and Delete.
        #expect(parts.filter(\.isItemAction).map(\.name) == [.addProperty, .delete])

        // No rows of its own sentence: nothing to read there.
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.subjects.append(CatalogSubject(
            id: "b3", ref: "LOC-3", sourceID: sourceID, subjectTypeID: "type-location", label: "", description: ""
        ))
        placeCard(model, "b3", 4, 0)
        model.session.setQueryValue(key, value: rows)
        let bare = try #require(model.currentSnapshot()?.bridge(id: "b3"))
        #expect(EvidenceBridgeCard.parts(for: bare, availability: .ready).filter { $0.name == .sentence }.allSatisfy { !$0.isSpoken })
    }

    /// AC-4.2: a row that competes for a one-value Property speaks "one of N values" after it, on a
    /// Subject and on a connection alike.
    @Test func aCompetingRowSpeaksItsNote() async throws {
        let (_, model) = await bridgeRowModel()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        for subjectID in ["s1", "b2"] {
            var first = try #require(rows.observations.first { $0.subjectID == subjectID })
            first.id = "obs-second-\(subjectID)"
            first.valueText = "Miller"
            rows.observations.append(first)
        }
        model.session.setQueryValue(key, value: rows)
        let snapshot = try #require(model.currentSnapshot())
        let text = model.displayText
        let note = L10n.EvidenceGraph.conflictOneOf(count: 2)
        func rowPart(_ id: String) -> EvidenceCardPart {
            EvidenceCardPart(id: id, action: id, name: .row(observationID: id), frame: .hit)
        }

        let subject = try #require(snapshot.primary(id: "s1"))
        let subjectLayout = EvidenceSubjectCardLayout(
            placed: subject, connectingFrom: false, orders: NameFormatOrders(), cardinalityByKey: ["occupation": .single]
        ).hitMap
        let occupation = text.spoken(
            rowPart("obs-occupation"), cardID: "s1", layout: subjectLayout
        )
        #expect(occupation?.hasSuffix(note) == true)
        let residence = text.spoken(
            rowPart("obs-residence"), cardID: "s1", layout: subjectLayout
        )
        #expect(residence?.contains(note) == false)

        let bridge = try #require(snapshot.bridge(id: "b2"))
        #expect(
            text.spoken(rowPart("obs-role"), cardID: "b2", layout: restingHitMap(bridge, in: snapshot))?
                .hasSuffix(note) == true
        )
    }

    /// A row's menu item run from VoiceOver does nothing once the row has left its card, as the
    /// right-click menu's does.
    @Test func aRowMenuActionForAGoneRowDoesNothing() async throws {
        let (_, model) = await editableModel()
        let row = EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")
        let target = try #require(model.menuTarget(subjectID: "s1", actionID: row))
        #expect(model.selection.ids.isEmpty)

        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.observations.removeAll { $0.id == "obs-occupation" }
        model.session.setQueryValue(key, value: rows)

        #expect(model.performMenuAction(subjectID: "s1", target: target, actionID: row) == nil)
        #expect(model.selection.ids.isEmpty)
        #expect(model.entry.editingObservationID == nil)
    }

    /// T-5 (D-3): the row open for editing opens no menu; another row does.
    @Test func rowMenuSkipsTheRowBeingEdited() async {
        let (_, model) = await editableModel()
        #expect(model.entry.open(.edit(observationID: "obs-occupation", subjectID: "s1")))
        model.openRowMenu(secondaryClick("s1", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")))
        #expect(model.rowMenu == nil)
        model.openRowMenu(secondaryClick("s1", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-residence")))
        #expect(model.rowMenu?.target == .row(observationID: "obs-residence"))
    }

    /// A close for row A's menu arriving after row B's menu opened leaves B's open; a close for B closes it.
    @Test func aStaleRowMenuCloseLeavesTheNewMenuOpen() async throws {
        let (_, model) = await editableModel()
        model.openRowMenu(secondaryClick("s1", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-occupation")))
        let first = try #require(model.rowMenu)
        model.openRowMenu(secondaryClick("s1", EvidenceSubjectCard.editPropertyActionID(observationID: "obs-residence")))
        let second = try #require(model.rowMenu)

        model.closeRowMenu(first)
        #expect(model.rowMenu == second)
        model.closeRowMenu(second)
        #expect(model.rowMenu == nil)
    }

    /// T-6 (S19-14 D-12, AC-1.1): a row's menu lists Edit, Move to Citation… then Delete…; the
    /// sentence's lists Move to Citation… alone. Each runs its action id.
    @Test func rowMenuItemsIncludeMove() {
        var ran: [String] = []
        let items = EvidenceRowMenu.items(target: .row(observationID: "o1")) { ran.append($0) }
        #expect(items.map { L10n.string($0.title) } == ["Edit", "Move to Citation…", "Delete…"])
        #expect(items.map(\.isEnabled) == [true, true, true])
        items.forEach { $0.action() }
        #expect(ran == [
            EvidenceSubjectCard.editPropertyActionID(observationID: "o1"),
            EvidenceSubjectCard.movePropertyActionID(observationID: "o1"),
            EvidenceSubjectCard.deletePropertyActionID(observationID: "o1"),
        ])
        #expect(EvidenceRowAction.parse(ran[1])?.observationID == "o1")
        #expect(EvidenceRowAction.parse(ran[1])?.action == .move)
        #expect(EvidenceRowAction.parse(ran[2])?.action == .delete)

        var sentenceRan: [String] = []
        let sentence = EvidenceRowMenu.items(target: .sentence(editsTerm: false)) { sentenceRan.append($0) }
        #expect(sentence.map { L10n.string($0.title) } == ["Move to Citation…"])
        sentence.forEach { $0.action() }
        #expect(sentenceRan == [EvidenceBridgeCard.moveSentenceActionID])

        let onSentence = EvidenceRowMenu(subjectID: "b2", target: .sentence(editsTerm: false), origin: .zero)
        #expect(onSentence.targetedActionID(onCard: "b2") == EvidenceBridgeCard.sentenceActionID)
        #expect(onSentence.targetedActionID(onCard: "s1") == nil)
    }

    /// T-5 (S19-14 D-10 – D-12, AC-2.1, AC-2.4): a secondary click on a cited bridge's sentence
    /// targets it; a card with no sentence rows opens nothing.
    @Test func sentenceMenuOpensOnACitedBridge() async {
        let (_, model) = await bridgeRowModel()
        model.openRowMenu(secondaryClick("b2", EvidenceBridgeCard.sentenceActionID))
        #expect(model.rowMenu == EvidenceRowMenu(
            subjectID: "b2", target: .sentence(editsTerm: false), origin: CGPoint(x: 12, y: 34)
        ))

        // A bridge with no rows of its own sentence, and a card that is not a bridge.
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.subjects.append(CatalogSubject(
            id: "b3", ref: "LOC-3", sourceID: sourceID, subjectTypeID: "type-location", label: "", description: ""
        ))
        placeCard(model, "b3", 4, 0)
        model.session.setQueryValue(key, value: rows)
        model.openRowMenu(secondaryClick("b3", EvidenceBridgeCard.sentenceActionID))
        #expect(model.rowMenu == nil)
        model.openRowMenu(secondaryClick("b2", EvidenceBridgeCard.sentenceActionID))
        model.openRowMenu(secondaryClick("s1", EvidenceBridgeCard.sentenceActionID))
        #expect(model.rowMenu == nil)

        // The header is not the sentence.
        model.openRowMenu(secondaryClick("b2", EvidenceBridgeCard.sentenceActionID))
        model.openRowMenu(secondaryClick("b2", EvidenceBridgeCard.deleteActionID))
        #expect(model.rowMenu == nil)

        // Move to Citation… from the menu does nothing once the card has lost its sentence.
        let menu = EvidenceRowMenu(subjectID: "b3", target: .sentence(editsTerm: false), origin: .zero)
        #expect(model.performRowMenuAction(menu: menu, actionID: EvidenceBridgeCard.moveSentenceActionID) == nil)
    }

    /// T-7 (D-6, D-11, AC-1.5): Edit does what a double-click does, and a gone row does nothing.
    @Test func rowMenuEditDoesWhatADoubleClickDoes() async {
        let (_, model) = await bridgeRowModel()
        let edit = { (subject: String, observation: String) in
            model.performRowMenuAction(
                menu: EvidenceRowMenu(subjectID: subject, target: .row(observationID: observation), origin: .zero),
                actionID: EvidenceSubjectCard.editPropertyActionID(observationID: observation)
            )
        }
        #expect(edit("s1", "obs-occupation") == nil)
        #expect(model.entry.editingObservationID == "obs-occupation")
        #expect(model.selection.single == "s1")

        #expect(edit("s1", "obs-birth") == nil)
        #expect(model.sheet?.rowValue?.kind == .date)

        // A connection's extra row opens in place, as a Subject's does.
        #expect(edit("b2", "obs-role") == nil)
        #expect(model.entry.editingObservationID == "obs-role")
        #expect(model.selection.single == "b2")

        // A row the card no longer holds does nothing.
        model.entry.close()
        #expect(edit("s1", "obs-gone") == nil)
        #expect(model.entry.editingObservationID == nil)
    }

    /// T-8 (D-10): the targeted row is on the menu's card only.
    @Test func rowMenuTargetsOneCard() {
        let menu = EvidenceRowMenu(subjectID: "s1", target: .row(observationID: "a"), origin: .zero)
        #expect(menu.targetedActionID(onCard: "s1") == EvidenceSubjectCard.editPropertyActionID(observationID: "a"))
        #expect(menu.targetedActionID(onCard: "s2") == nil)
    }

    // MARK: Move to Citation (S19-14)

    /// `editableModel()` with Citation `y` listed beside `x` on Artifact `a`, the graph's rows in the
    /// store, and a Likeness row `obs-likeness` on `x`.
    private func movableModel() async -> (FakeStore, EvidenceGraphModel) {
        let (store, model) = await editableModel()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.observations.append(CatalogObservation(
            id: "obs-likeness", ref: "OBS-obs-likeness", citationID: "x", subjectID: "s1", propertyID: "prop-likeness",
            polarity: "positive", valueText: "", valueInteger: nil, valueDateID: "", valueNameID: "",
            valueSubjectID: "", valueTermID: "", propertyKey: "likeness", propertyLabel: "Likeness",
            propertyValueType: PropertyValueType.depiction.rawValue
        ))
        model.session.setQueryValue(key, value: rows)
        model.session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "a"),
            value: [citationRow("x", ref: "CIT-X"), citationRow("y", ref: "CIT-Y")]
        )
        store.observationsByGraph[graphID] = rows.observations
        return (store, model)
    }

    /// T-8 (S19-14 D-14, D-15, AC-1.2, AC-2.2, AC-3.1): the sheet opens on the row's Artifact and
    /// Citation with nothing chosen; a picture and a sentence say so; an open row closes first.
    @Test func beginMoveOpensOnTheRowsArtifact() async throws {
        let (_, model) = await movableModel()
        #expect(model.entry.open(.edit(observationID: "obs-residence", subjectID: "s1")))
        await model.beginMoveRow(observationID: "obs-occupation", subjectID: "s1")
        #expect(model.entry.editingObservationID == nil)
        var draft = try #require(model.sheet?.moveDraft)
        #expect(draft.moving == .row)
        #expect(draft.observationID == "obs-occupation")
        #expect(draft.artifactID == "a" && draft.currentArtifactID == "a" && draft.currentCitationID == "x")
        #expect(draft.subtitle == "Occupation, Farmer")
        #expect(draft.citationID.isEmpty && !draft.canConfirm)
        model.chooseMoveCitation("x")
        #expect(model.sheet?.moveDraft?.canConfirm == false)
        model.chooseMoveCitation("y")
        #expect(model.sheet?.moveDraft?.canConfirm == true)
        // Another Artifact lists its own Citations and chooses none.
        model.chooseMoveArtifact("b")
        draft = try #require(model.sheet?.moveDraft)
        #expect(draft.artifactID == "b" && draft.citationID.isEmpty && !draft.canConfirm)
        model.cancelSheet()

        await model.beginMoveRow(observationID: "obs-likeness", subjectID: "s1")
        let picture = try #require(model.sheet?.moveDraft)
        #expect(picture.moving == .picture && !picture.choosesArtifact)
        model.chooseMoveArtifact("b")
        #expect(model.sheet?.moveDraft?.artifactID == "a")
        model.cancelSheet()

        let (_, bridgeModel) = await bridgeRowModel()
        bridgeModel.session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: bridgeModel.session.projectKey, graphId: graphID, artifactId: "a"),
            value: [citationRow("x", ref: "CIT-X")]
        )
        await bridgeModel.beginMoveSentence(subjectID: "b2")
        let sentence = try #require(bridgeModel.sheet?.moveDraft)
        #expect(sentence.moving == .sentence && sentence.observationID == "obs-event" && sentence.ref == "LOC-2")
        let snapshot = try #require(bridgeModel.currentSnapshot())
        let bridge = try #require(snapshot.bridge(id: "b2"))
        #expect(sentence.subtitle == EvidenceBridgeEdgeSummary.sentence(for: bridge, in: snapshot, orders: bridgeModel.session.nameFormat))

        // A row the card does not hold opens nothing.
        bridgeModel.cancelSheet()
        await bridgeModel.beginMoveRow(observationID: "obs-gone", subjectID: "s1")
        #expect(bridgeModel.sheet == nil)
    }

    /// T-9 (S19-14 D-14, AC-1.7): the Move sheet holds no typed work, so Cancel closes with no question.
    @Test func moveSheetAsksNothingOnCancel() async {
        let (_, model) = await movableModel()
        await model.beginMoveRow(observationID: "obs-occupation", subjectID: "s1")
        model.chooseMoveCitation("y")
        #expect(model.sheet?.isDirty(row: model.rowSheetState) == false)
        model.cancelSheet()
        #expect(model.sheet == nil)
    }

    /// T-10 (S19-14 D-7, D-18, AC-1.3): confirming runs one move, the cached row cites the target, the
    /// sheet closes, a toast names the ref and the target, and the selected Citation stays.
    @Test func confirmMoveMovesAndToasts() async {
        let (store, model) = await movableModel()
        store.nextWriteEffects = CatalogWriteEffects(evidenceGraphs: [graphID], patchedEvidenceGraphs: [graphID])
        await model.beginMoveRow(observationID: "obs-occupation", subjectID: "s1")
        model.chooseMoveCitation("y")
        let ok = await model.confirmMove()
        #expect(ok)
        #expect(model.sheet == nil)
        #expect(store.script.calls(CoreMethod.moveObservation).count == 1)
        #expect(model.currentSnapshot()?.savedRow("obs-occupation", onCard: "s1")?.citationID == "y")
        #expect(model.citations.selectedCitationID == "x")
        let toasts = model.session.toasts.entries
        #expect(toasts.count == 1)
        #expect(toasts.first?.tone == .success)
        #expect(toasts.first?.title == L10n.string(L10n.EvidenceGraph.toastObservationMovedTitle))
        #expect(toasts.first?.message == L10n.EvidenceGraph.toastMovedBody(ref: "OBS-obs-occupation", citationRef: "CIT-Y"))
    }

    /// T-11 (S19-14 D-18, AC-1.8): a failed move keeps the sheet and the choice and shows the message.
    @Test func confirmMoveFailureKeepsTheSheet() async {
        let (store, model) = await movableModel()
        store.script.fail(CoreMethod.moveObservation, with: EditFailure())
        await model.beginMoveRow(observationID: "obs-occupation", subjectID: "s1")
        model.chooseMoveCitation("y")
        let ok = await model.confirmMove()
        #expect(!ok)
        let draft = model.sheet?.moveDraft
        #expect(draft?.citationID == "y")
        #expect(draft?.error == L10n.Errors.message(for: EditFailure()))
        #expect(draft?.isSaving == false)
        #expect(model.session.toasts.entries.isEmpty)
        // A choice clears the message.
        model.chooseMoveCitation("x")
        #expect(model.sheet?.moveDraft?.error == nil)
    }

    /// T-9 (D-7, AC-2.1, AC-1.4): Delete presents the row's Impact, titled with its words.
    @Test func beginDeleteObservationPresentsItsImpact() async {
        let (store, model) = await bridgeRowModel()
        store.observationsByGraph[graphID] = model.currentSnapshot()?.primary(id: "s1")?.observations ?? []
        await model.beginDeleteObservation("obs-occupation", subjectID: "s1")
        #expect(model.pendingImpact?.target.kind == "observation")
        #expect(model.pendingImpact?.target.id == "obs-occupation")
        #expect(model.pendingImpact?.target.ref == "OBS-obs-occupation")
        #expect(model.pendingImpact?.target.title == "Occupation, Farmer")
        model.deleteImpact.cancel()

        await model.beginDeleteObservation("obs-role", subjectID: "b2")
        #expect(model.pendingImpact?.target.id == "obs-role")
        model.deleteImpact.cancel()

        // A row that is gone, or on another card, or a bridge's sentence row, presents nothing.
        await model.beginDeleteObservation("obs-gone", subjectID: "s1")
        await model.beginDeleteObservation("obs-occupation", subjectID: "s2")
        await model.beginDeleteObservation("obs-event", subjectID: "b2")
        #expect(model.pendingImpact == nil)
    }

    /// T-10 (D-8, AC-2.2): confirming deletes the Observation only; the row leaves the graph and a toast names it.
    @Test func confirmDeletesTheObservation() async {
        let (store, model) = await editableModel()
        store.observationsByGraph[graphID] = model.currentSnapshot()?.primary(id: "s1")?.observations ?? []
        store.nextWriteEffects = CatalogWriteEffects(
            evidenceGraphs: [graphID], patchedEvidenceGraphs: [graphID],
            deleted: [CatalogWriteEffectsDeleted(entity: .observation, ids: ["obs-occupation"])]
        )
        await model.beginDeleteObservation("obs-occupation", subjectID: "s1")
        let ok = await model.confirmPendingImpact()
        #expect(ok)
        #expect(model.pendingImpact == nil)
        #expect(store.recordedCalls.filter { $0 == "deleteObservation id=obs-occupation" }.count == 1)
        #expect(store.recordedCalls.contains { $0.hasPrefix("deleteSubject") } == false)
        #expect(model.currentSnapshot()?.savedRow("obs-occupation", onCard: "s1") == nil)
        #expect(model.currentSnapshot()?.savedRow("obs-residence", onCard: "s1") != nil)
        let toasts = model.session.toasts.entries
        #expect(toasts.count == 1)
        #expect(toasts.first?.tone == .success)
        #expect(toasts.first?.title == L10n.string(L10n.EvidenceGraph.toastObservationDeletedTitle))
        #expect(toasts.first?.message == L10n.EvidenceGraph.toastDeletedBody(ref: "OBS-obs-occupation"))
    }

    /// T-11 (D-9, AC-2.5, AC-2.6): an Impact read error is the canvas notice; a failed delete stays in the confirm.
    @Test func deleteObservationFailuresAreShown() async {
        let (store, model) = await editableModel()
        store.script.fail(CoreMethod.getDeleteImpact, with: EditFailure())
        await model.beginDeleteObservation("obs-occupation", subjectID: "s1")
        #expect(model.pendingImpact == nil)
        if case .deleteError = model.canvasNotice {} else {
            Issue.record("canvasNotice \(String(describing: model.canvasNotice)), want .deleteError")
        }
        store.script.fail(CoreMethod.getDeleteImpact, with: nil)

        // The store holds no such Observation, so the delete itself throws after the confirm opens.
        store.deleteImpactByID["obs-occupation"] = CatalogDeleteImpact(allowed: true, gate: .ok, groups: [])
        await model.beginDeleteObservation("obs-occupation", subjectID: "s1")
        #expect(model.pendingImpact != nil)
        let ok = await model.confirmPendingImpact()
        #expect(!ok)
        #expect(model.pendingImpact != nil)
        #expect(model.deleteImpact.error != nil)
        #expect(model.currentSnapshot()?.savedRow("obs-occupation", onCard: "s1") != nil)
        #expect(model.session.toasts.entries.isEmpty)
    }

    /// T-12 (D-7, AC-2.7): Delete on another row closes the open row with no question, then asks.
    @Test func deletePropertyClosesTheOpenRow() async {
        let (_, model) = await editableModel()
        _ = model.performCardAction(subjectID: "s1", actionID: EvidenceSubjectCard.addPropertyActionID)
        model.entry.choose(propertyID: "prop-occupation")
        model.entry.setText("Typed", number: false)
        #expect(model.entry.liveSubjectID == "s1")

        let location = model.performCardAction(
            subjectID: "s1", actionID: EvidenceSubjectCard.deletePropertyActionID(observationID: "obs-residence")
        )
        #expect(location == nil)
        #expect(model.entry.liveSubjectID == nil)
        let presented = await waitUntil { model.pendingImpact != nil }
        #expect(presented)
        #expect(model.pendingImpact?.target.id == "obs-residence")
    }

    @Test func openShownFileReportsAMissingFileAndKeepsTheSelection() async {
        let model = await fileModel(artifactIDs: ["a", "b"])
        model.citations.selectArtifact("b")
        await model.citations.openShownFile()
        #expect(
            model.citations.fileOpenError
                == L10n.EvidenceGraph.fileNotFoundMessage(name: "Page b", filename: "b.jpg")
        )
        #expect(model.citations.memory.artifactID == "b")
        #expect(model.citations.shownArtifactID == "b")

        model.citations.selectArtifact("a")
        #expect(model.citations.fileOpenError == nil)
        #expect(model.citations.memory.artifactID == "a")
    }

    @Test func openShownFileRefusesAScriptByItsTypeAndNamesTheFile() async throws {
        defer { try? FileManager.default.removeItem(atPath: projectDir) }
        let rel = "objects/aa/bb/aabb.sh"
        try ArtifactFileFixtures.write(Data("x".utf8), projectDir: projectDir, relPath: rel, mode: 0o644)
        let model = await fileModel(artifactIDs: ["a"], relPath: rel)
        let row = try #require(model.citations.artifactRows.first)
        await model.citations.openShownFile()
        #expect(model.citations.fileOpenError == L10n.ObjectOpen.refused(filename: row.displayFilename))
        if case .fileOpenFailed = model.canvasNotice {} else {
            Issue.record("canvasNotice \(String(describing: model.canvasNotice)), want .fileOpenFailed")
        }
    }

    @Test func openShownFileIgnoresASecondPressWhileOpening() async {
        let model = await fileModel(artifactIDs: ["a"])
        let opener = SuspendedOpener()
        model.citations.openObject = { await opener.open($0, $1) }
        let first = Task { await model.citations.openShownFile() }
        await opener.untilCalled()
        #expect(model.citations.isOpeningFile)
        await model.citations.openShownFile()
        #expect(opener.calls == 1)
        opener.resume(with: .notOpened)
        await first.value
        #expect(!model.citations.isOpeningFile)
        #expect(model.citations.fileOpenError != nil)
    }

    @Test func armingAToolClearsTheMissingFileError() async {
        let model = await fileModel(artifactIDs: ["a"])
        func missingFileError() async -> String? {
            await model.citations.openShownFile()
            return model.citations.fileOpenError
        }

        #expect(await missingFileError() != nil)
        model.toggle(.place(.person))
        #expect(model.tool == .place(.person))
        #expect(model.citations.fileOpenError == nil)

        #expect(await missingFileError() != nil)
        model.toggle(.connect(origin: nil))
        #expect(model.tool == .connect(origin: nil))
        #expect(model.citations.fileOpenError == nil)

        #expect(await missingFileError() != nil)
        model.toggle(.select)
        #expect(model.tool == .select)
        #expect(model.citations.fileOpenError == nil)
    }

    // MARK: Box select and group move (S10-20)

    /// Persons `p1` (2, 3), `p2` (4, 3), `p3` (8, 3) and a participation bridge `b1` between them.
    private func groupModel() -> (FakeStore, EvidenceGraphModel) {
        let store = makeStore()
        func person(_ id: String) -> CatalogSubject {
            CatalogSubject(
                id: id, ref: "CPR-\(id)", sourceID: sourceID, subjectTypeID: personTypeID,
                label: id, description: ""
            )
        }
        let bridge = CatalogSubject(
            id: "b1", ref: "CPA-1", sourceID: sourceID, subjectTypeID: "type-participation",
            label: "", description: ""
        )
        let subjects = [person("p1"), person("p2"), person("p3"), bridge]
        let positions = [
            CatalogSubjectPosition(subjectID: "p1", gridX: 2, gridY: 3),
            CatalogSubjectPosition(subjectID: "p2", gridX: 4, gridY: 3),
            CatalogSubjectPosition(subjectID: "p3", gridX: 8, gridY: 3),
            CatalogSubjectPosition(subjectID: "b1", gridX: 3, gridY: 3),
        ]
        store.subjectsByGraph[graphID] = subjects
        for position in positions { store.subjectPositionsBySubject[position.subjectID] = position }
        let model = makeModel(store: store)
        seedFields(model.session, store: store)
        seedEvidenceGraph(
            model.session,
            graphID: graphID,
            rows: graphRows(
                graphId: graphID,
                subjects: subjects
            ),
            cells: (positions).cellsBySubject
        )
        return (store, model)
    }

    @Test func shiftClickTogglesCardsInTheSelection() {
        let (_, model) = groupModel()
        model.selectSubject(id: "p1")
        model.toggleSubjectInSelection(id: "p2")
        #expect(model.selection.ids == ["p1", "p2"])
        model.toggleSubjectInSelection(id: "b1")
        #expect(model.selection.ids == ["p1", "p2", "b1"])
        model.toggleSubjectInSelection(id: "p1")
        #expect(model.selection.ids == ["p2", "b1"])
        model.toggleSubjectInSelection(id: "ghost")
        #expect(model.selection.ids == ["p2", "b1"])
        model.activateSubject(id: "p3")
        model.toggleSubjectInSelection(id: "p3")
        #expect(model.selection.ids.isEmpty)
        #expect(model.selection.activated == nil)
        model.replacePrimarySelection(["p1", "p2"])
        #expect(model.beginGroupDrag(anchor: "p1") == ["p1", "p2"])
    }

    @Test func rectangleReplacesOrAddsAndDisarmsSelect() {
        let (_, model) = groupModel()
        model.toggle(.select)
        model.finishRectangleSelection(["p1", "p2"], additive: false)
        #expect(model.selection.ids == ["p1", "p2"])
        #expect(model.tool == nil)
        model.selectSubject(id: "p3")
        model.finishRectangleSelection(["p1"], additive: true)
        #expect(model.selection.ids == ["p1", "p3"])
        model.toggle(.select)
        model.finishRectangleSelection([], additive: false)
        #expect(model.selection.ids.isEmpty)
        #expect(model.tool == nil)
        model.toggle(.select)
        model.selectSubject(id: "p1")
        model.selectSubject(id: nil)
        #expect(model.tool == .select)
    }

    @Test func rectangleSelectionKeepsBridges() {
        let (_, model) = groupModel()
        model.replacePrimarySelection(["p1", "b1"])
        #expect(model.selection.ids == ["p1", "b1"])
        model.selectSubject(id: "b1")
        #expect(model.selection.single == "b1")
        model.replacePrimarySelection(["p1", "p2"])
        #expect(model.selection.single == nil)
        model.tool = .select
        model.selectSubject(id: nil)
        #expect(model.tool == .select)
        #expect(model.selection.ids.isEmpty)
    }

    @Test func groupDragKeepsTheSet() {
        let (_, model) = groupModel()
        model.replacePrimarySelection(["p1", "p2"])
        #expect(model.beginGroupDrag(anchor: "p1") == ["p1", "p2"])
        #expect(model.groupDragIDs == ["p1", "p2"])
        #expect(model.selection.ids == ["p1", "p2"])
        model.replacePrimarySelection(["p1", "b1"])
        #expect(model.beginGroupDrag(anchor: "b1") == ["b1", "p1"])
        #expect(model.groupDragIDs == ["b1", "p1"])
        #expect(model.selection.ids == ["b1", "p1"])
        #expect(model.beginGroupDrag(anchor: "p3") == ["p3"])
        #expect(model.groupDragIDs == ["p3"])
        #expect(model.selection.ids == ["p3"])
    }

    @Test func arrowMovesEachSelectedSubject() {
        let (_, model) = groupModel()
        model.replacePrimarySelection(["p2", "p1", "b1"])
        model.tool = .select
        let effect = model.handleKey(.arrow(dx: 1, dy: 0), paletteHasFocus: false)
        #expect(effect.handled)
        #expect(effect.moves == [
            cellMove("p1", 2, 3, by: 1, 0),
            cellMove("p2", 4, 3, by: 1, 0),
            cellMove("b1", 3, 3, by: 1, 0),
        ])
        // Return and Space do nothing while Select is armed or several are selected.
        #expect(model.handleKey(.return, paletteHasFocus: false) == EvidenceGraphModel.KeyEffect())
        #expect(model.handleKey(.space, paletteHasFocus: false) == EvidenceGraphModel.KeyEffect())
    }

    @Test func moveSubjectsPatchesEachCellAndPersistsInOrder() async {
        let (store, model) = groupModel()
        model.replacePrimarySelection(["p1", "p2"])
        let effect = model.handleKey(.arrow(dx: 1, dy: 0), paletteHasFocus: false)
        model.moveSubjects(effect.moves)
        await model.positions.lastWrite?.value
        #expect(model.gridCell(for: "p1")?.gridX == 3)
        #expect(model.gridCell(for: "p2")?.gridX == 5)
        #expect(model.gridCell(for: "p3")?.gridX == 8)
        #expect(store.subjectPositionsBySubject["p1"]?.gridX == 3)
        #expect(store.subjectPositionsBySubject["p2"]?.gridX == 5)
    }

    @Test func commitGroupDragSnapsEachCard() async {
        let (store, model) = groupModel()
        model.replacePrimarySelection(["p1", "p2"])
        _ = model.beginGroupDrag(anchor: "p1")
        let moved = model.commitGroupDrag(anchor: "p1", delta: CGSize(width: 40, height: 0))
        #expect(moved.map(\.subjectID) == ["p1", "p2"])
        #expect(moved.map(\.to.gridX) == [3, 5])
        #expect(moved.map(\.to.gridY) == [3, 3])
        #expect(model.positions.lastWrite != nil)
        #expect(model.groupDragIDs.isEmpty)
        await model.positions.lastWrite?.value
        #expect(store.subjectPositionsBySubject["p1"]?.gridX == 3)
        #expect(store.subjectPositionsBySubject["p2"]?.gridX == 5)
        // b1 was not selected, so the relationship stays on its cell.
        #expect(model.gridCell(for: "b1")?.gridX == 3)
        #expect(store.subjectPositionsBySubject["b1"]?.gridX == 3)
    }

    @Test func commitGroupDragMovesASelectedBridge() async {
        let (store, model) = groupModel()
        model.replacePrimarySelection(["p1", "b1"])
        _ = model.beginGroupDrag(anchor: "p1")
        let moved = model.commitGroupDrag(anchor: "p1", delta: CGSize(width: 40, height: 0))
        #expect(moved.map(\.subjectID) == ["p1", "b1"])
        #expect(moved.map(\.to.gridX) == [3, 4])
        await model.positions.lastWrite?.value
        #expect(store.subjectPositionsBySubject["p1"]?.gridX == 3)
        #expect(store.subjectPositionsBySubject["b1"]?.gridX == 4)
        #expect(store.subjectPositionsBySubject["p2"]?.gridX == 4)
    }

    @Test func selectStaysAvailableWithoutAnArtifact() async {
        let store = makeStore()
        store.evidenceGraphsByProject[projectDir] = [
            CatalogEvidenceGraph(
                id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Default", description: "", artifactIDs: []
            ),
        ]
        let model = makeModel(store: store)
        await model.prepare()
        #expect(model.canCite == false)
        model.replacePrimarySelection([])
        model.toggle(.select)
        #expect(model.tool == .select)
        #expect(model.inputMode == .selecting)
        model.toggle(.place(.person))
        #expect(model.tool == .select)

        // The cards chosen before Escape stay chosen.
        let (_, grouped) = groupModel()
        grouped.replacePrimarySelection(["p1", "p2"])
        grouped.toggle(.select)
        let effect = grouped.handleKey(.escape, paletteHasFocus: false)
        #expect(effect.handled)
        #expect(grouped.tool == nil)
        #expect(grouped.selection.ids == ["p1", "p2"])
        #expect(L10n.string(L10n.EvidenceGraph.toolSelectHelp) == "Shift-drag to select")
    }

    @Test func selectAndTheCiteToolsDisarmEachOther() async {
        let store = makeStore()
        let model = makeModel(store: store)
        await model.prepare()
        model.toggle(.select)
        model.toggle(.place(.person))
        #expect(model.tool == .place(.person))
        #expect(model.inputMode == .placing(.person))
        model.toggle(.select)
        #expect(model.tool == .select)
        #expect(model.inputMode == .selecting)
        model.toggle(.connect(origin: nil))
        #expect(model.tool == .connect(origin: nil))
        #expect(model.inputMode == .connecting)
        model.toggle(.select)
        #expect(model.tool == .select)
        // Pressing Select again disarms it. Disarm clears it as well.
        model.toggle(.select)
        #expect(model.inputMode == .idle)
        model.toggle(.select)
        model.disarm()
        #expect(model.tool == nil)
    }
    // MARK: Connect onto the selected Citation (S19-15)

    /// `editableModel()` (Citation `x` selected on Artifact `a`) with an Event `e1` and a Place `pl1` beside
    /// Persons `s1` and `s2`, the edge Properties the connect rules write, and the store holding the graph.
    private func connectModel(selectingCitation: Bool = true) async -> (FakeStore, EvidenceGraphModel) {
        let (store, model) = await editableModel(selectingCitation: selectingCitation)
        func edge(_ key: String, _ label: String) -> CatalogProperty {
            property("prop-\(key)-edge", key, label, "subject")
        }
        store.propertiesByProject[projectDir, default: []].append(contentsOf: [
            edge("person", "Person"), edge("event", "Event"), edge("place", "Place"), edge("related_to", "Related to"),
        ])
        store.propertyTermsByProperty["prop-role", default: []].append(CatalogPropertyTerm(
            id: "term-father", propertyID: "prop-role", key: "father", origin: "provenencia", label: "Father", description: ""
        ))
        seedFields(model.session, store: store)
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.subjects += [
            CatalogSubject(id: "e1", ref: "CEV-1", sourceID: sourceID, subjectTypeID: "type-event", label: "Birth", description: ""),
            CatalogSubject(id: "pl1", ref: "CPL-1", sourceID: sourceID, subjectTypeID: "type-place", label: "Leeds", description: ""),
        ]
        let added = [
            CatalogSubjectPosition(subjectID: "s1", gridX: 0, gridY: 0),
            CatalogSubjectPosition(subjectID: "s2", gridX: 1, gridY: 0),
            CatalogSubjectPosition(subjectID: "e1", gridX: 3, gridY: 0),
            CatalogSubjectPosition(subjectID: "pl1", gridX: 4, gridY: 0),
        ]
        model.session.setQueryValue(key, value: rows)
        for position in added { placeCard(model, position.subjectID, position.gridX, position.gridY) }
        store.subjectsByGraph[graphID] = rows.subjects
        for position in added { store.subjectPositionsBySubject[position.subjectID] = position }
        return (store, model)
    }

    private func connectCalls(_ store: FakeStore) -> [String] {
        store.recordedCalls.filter { $0.hasPrefix("createCitedBridge") }
    }

    /// T-1 (AC-1.1, D-4): a pair whose type has no term is written at once on the selected Citation.
    @Test func aConnectionWithNoTermSavesAtOnce() async throws {
        let (store, model) = await connectModel()
        store.recordedCalls = []
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        #expect(model.tool?.connectOrigin == "e1")
        // A second pick while the first writes writes nothing more.
        let first = Task { await model.handleConnectPick(subjectID: "pl1") }
        await model.handleConnectPick(subjectID: "pl1")
        await first.value
        #expect(connectCalls(store) == ["createCitedBridge citationID=x observations=2"])
        #expect(model.sheet == nil)
        #expect(model.tool == nil)
        let bridgeID = try #require(model.selection.single)
        #expect(store.subjectsByGraph[graphID]?.contains { $0.id == bridgeID } == true)
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .success)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.toastConnectionSavedTitle))
        let ref = try #require(store.subjectsByGraph[graphID]?.first { $0.id == bridgeID }?.ref)
        // The toast reads the sentence the saved card reads, and its ref.
        let loaded = await waitUntil(timeout: .seconds(5)) { model.currentSnapshot()?.bridge(id: bridgeID) != nil }
        #expect(loaded)
        let snapshot = try #require(model.currentSnapshot())
        let saved = try #require(snapshot.bridge(id: bridgeID))
        let sentence = EvidenceBridgeEdgeSummary.sentence(for: saved, in: snapshot, orders: model.session.nameFormat)
        #expect(!sentence.isEmpty)
        #expect(toast.message == L10n.EvidenceGraph.toastConnectionSavedBody(sentence: sentence, ref: ref))
    }

    /// T-2 (AC-1.2, D-3): a pair whose type has a term opens the sheet and writes nothing.
    @Test func aConnectionWithATermOpensTheSheet() async throws {
        let (store, model) = await connectModel()
        store.recordedCalls = []
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "s1")
        await model.handleConnectPick(subjectID: "e1")
        let draft = try #require(model.sheet?.connectDraft)
        #expect(draft.termProperty.key == "role")
        #expect(draft.citationID == "x")
        // The Citation line reads as the Citation menus close it: no description reads its first transcription line.
        let citation = try #require(store.citationsByID["x"])
        #expect(citation.description.isEmpty)
        #expect(draft.citationLine == CitationLineDisplay.closedLabel(citation))
        #expect(draft.citationLine == L10n.CitationMenuRow.citationClosed("CIT-X", "text"))
        #expect(connectCalls(store).isEmpty)
        #expect(model.tool?.connectOrigin == "s1")
    }

    /// T-3 (AC-1.3, D-15): choosing a term and confirming writes the connection with its term row; the
    /// sheet's subtitle is the sentence the saved card reads.
    @Test func theSheetSavesTheChosenTerm() async throws {
        let (store, model) = await connectModel()
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "s1")
        await model.handleConnectPick(subjectID: "e1")
        model.chooseConnectTerm("term-father")
        store.recordedCalls = []
        let ok = await model.confirmConnect()
        #expect(ok)
        #expect(connectCalls(store) == ["createCitedBridge citationID=x observations=3"])
        #expect(model.sheet == nil)
        #expect(model.tool == nil)

        let again = await connectModel()
        let spouse = again.1
        spouse.toggle(.connect(origin: nil))
        await spouse.handleConnectPick(subjectID: "s1")
        await spouse.handleConnectPick(subjectID: "s2")
        let draft = try #require(spouse.sheet?.connectDraft)
        #expect(draft.termProperty.key == "relationship_type")
        spouse.chooseConnectTerm("term-spouse")
        let chosen = try #require(spouse.sheet?.connectDraft)
        let subtitle = spouse.connectSubtitle(chosen)
        #expect(!subtitle.isEmpty)
        #expect(await spouse.confirmConnect())
        let savedID = try #require(spouse.selection.single)
        let loaded = await waitUntil(timeout: .seconds(5)) { spouse.currentSnapshot()?.bridge(id: savedID) != nil }
        #expect(loaded)
        let snapshot = try #require(spouse.currentSnapshot())
        let saved = try #require(snapshot.bridge(id: savedID))
        #expect(subtitle == EvidenceBridgeEdgeSummary.sentence(for: saved, in: snapshot, orders: spouse.session.nameFormat))
    }

    /// T-4 (AC-1.4, AC-1.5): a typed term is added, then connected; a refused connection keeps the term.
    @Test func aNewTermIsAddedThenConnected() async throws {
        let (store, model) = await connectModel()
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "s1")
        await model.handleConnectPick(subjectID: "e1")
        model.beginConnectNewTerm(typed: "Godparent")
        #expect(model.sheet?.connectDraft?.newTerm?.label == "Godparent")
        store.recordedCalls = []
        #expect(await model.confirmConnect())
        #expect(store.propertyTermsByProperty["prop-role"]?.contains { $0.label == "Godparent" } == true)
        #expect(connectCalls(store) == ["createCitedBridge citationID=x observations=3"])

        let (failing, retry) = await connectModel()
        failing.createCitedBridgeError = CoreInvokeError.failed(status: 1)
        retry.toggle(.connect(origin: nil))
        await retry.handleConnectPick(subjectID: "s1")
        await retry.handleConnectPick(subjectID: "e1")
        retry.beginConnectNewTerm(typed: "Godparent")
        #expect(await retry.confirmConnect() == false)
        let draft = try #require(retry.sheet?.connectDraft)
        let added = try #require(failing.propertyTermsByProperty["prop-role"]?.first { $0.label == "Godparent" })
        #expect(draft.values.termID == added.id)
        #expect(draft.newTerm == nil)
        #expect(draft.error != nil)
        #expect(draft.isSaving == false)
    }

    /// T-5 (AC-1.6, D-16): Cancel keeps the first pick; a typed term is unsaved work; a gone end is refused.
    @Test func cancelKeepsTheFirstPick() async throws {
        let (store, model) = await connectModel()
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "s1")
        await model.handleConnectPick(subjectID: "e1")
        #expect(model.sheet?.connectDraft?.isDirty == false)
        model.beginConnectNewTerm(typed: "Godparent")
        #expect(model.sheet?.connectDraft?.isDirty == true)
        model.cancelConnect()
        #expect(model.sheet == nil)
        #expect(model.tool == .connect(origin: "s1"))

        await model.handleConnectPick(subjectID: "e1")
        model.chooseConnectTerm("term-father")
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        rows.subjects.removeAll { $0.id == "e1" }
        model.session.setQueryValue(key, value: rows)
        store.recordedCalls = []
        #expect(await model.confirmConnect() == false)
        #expect(model.sheet?.connectDraft?.error == L10n.string(L10n.EvidenceGraph.connectEndGone))
        #expect(connectCalls(store).isEmpty)
    }

    /// T-7 (AC-1.7, D-7): a shown Artifact with no Citation refuses the connection and keeps the first pick.
    @Test func noCitationRefusesTheConnection() async throws {
        let (store, model) = await connectModel()
        model.session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: model.session.projectKey, graphId: graphID, artifactId: "a"),
            value: [CatalogListedCitation]()
        )
        store.recordedCalls = []
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        await model.handleConnectPick(subjectID: "pl1")
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .danger)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.connectNeedsCitationTitle))
        #expect(connectCalls(store).isEmpty)
        #expect(model.sheet == nil)
        #expect(model.tool?.connectOrigin == "e1")
    }

    /// F-1 (UX-1, CON-5): a ready pair with no Citation selected says so and keeps the first pick.
    @Test func aPairWithNoSelectedCitationSaysSo() async throws {
        let (store, model) = await connectModel(selectingCitation: false)
        #expect(model.citations.selectedCitationID == nil)
        #expect(model.citeAvailability == .ready)
        store.recordedCalls = []
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        await model.handleConnectPick(subjectID: "pl1")
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .danger)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.connectNeedsCitationTitle))
        #expect(toast.message == L10n.string(L10n.EvidenceGraph.connectNeedsCitationBody))
        #expect(connectCalls(store).isEmpty)
        #expect(model.tool?.connectOrigin == "e1")
    }

    /// F-1: a no-term write the rule refuses, and one the engine fails, each say so and keep the first pick.
    @Test func aRefusedNoTermWriteSaysSo() async throws {
        let (store, model) = await connectModel()
        // The Property the Place end writes is gone: the write refuses the pair.
        store.propertiesByProject[projectDir]?.removeAll { $0.key == "place" }
        seedFields(model.session, store: store)
        store.recordedCalls = []
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        await model.handleConnectPick(subjectID: "pl1")
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .danger)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.connectFailedTitle))
        #expect(toast.message == ObservationEntryRefusal.refusedPair.message)
        #expect(connectCalls(store).isEmpty)
        #expect(model.tool?.connectOrigin == "e1")
    }

    /// F-9 (CON-4): an engine failure of a no-term write shows the engine's message and keeps the first pick.
    @Test func aFailedNoTermWriteKeepsTheFirstPick() async throws {
        let (store, model) = await connectModel()
        store.createCitedBridgeError = CoreInvokeError.failed(status: 1)
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "e1")
        await model.handleConnectPick(subjectID: "pl1")
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .danger)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.connectFailedTitle))
        #expect(toast.message == L10n.Errors.message(for: CoreInvokeError.failed(status: 1)))
        #expect(model.tool?.connectOrigin == "e1")
        #expect(model.sheet == nil)
    }

    /// F-7 (UX-2): Connect disarmed while the term list loads opens no sheet.
    @Test func escapeWhileTheTermsLoadOpensNoSheet() async {
        let (store, model) = await connectModel()
        let hold = store.script.hold(CoreMethod.listPropertyTerms)
        hold.isOn = true
        model.toggle(.connect(origin: nil))
        await model.handleConnectPick(subjectID: "s1")
        let second = Task { await model.handleConnectPick(subjectID: "e1") }
        #expect(await waitUntil { hold.count == 1 })
        model.disarm()
        hold.isOn = false
        hold.release()
        await second.value
        #expect(model.sheet == nil)
        #expect(model.tool == nil)
    }

    /// `connectModel()` with a Participation `b9` joining `s1` and `e1`, on `x`, with a Role row `obs-b9-role`
    /// (Witness) when `withTerm`, and `b8` of the same pair with none.
    private func termBridgeModel(withTerm: Bool = true) async -> (FakeStore, EvidenceGraphModel) {
        let (store, model) = await connectModel()
        func row(_ id: String, _ bridge: String, _ key: String, subject: String = "", term: String = "") -> CatalogObservation {
            CatalogObservation(
                id: id, ref: "OBS-\(id)", citationID: "x", subjectID: bridge, propertyID: "prop-\(key)\(term.isEmpty ? "-edge" : "")",
                polarity: "positive", valueText: "", valueInteger: nil, valueDateID: "", valueNameID: "",
                valueSubjectID: subject, valueTermID: term, propertyKey: key, propertyLabel: key.capitalized,
                propertyValueType: term.isEmpty ? "subject" : "term"
            )
        }
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        let id = withTerm ? "b9" : "b8"
        rows.subjects.append(CatalogSubject(
            id: id, ref: "PTN-\(id)", sourceID: sourceID, subjectTypeID: "type-participation", label: "", description: ""
        ))
        rows.observations += [
            row("obs-\(id)-person", id, "person", subject: "s1"), row("obs-\(id)-event", id, "event", subject: "e1"),
        ]
        if withTerm { rows.observations.append(row("obs-b9-role", id, "role", term: "term-witness")) }
        model.session.setQueryValue(key, value: rows)
        placeCard(model, id, 6, 0)
        store.subjectsByGraph[graphID] = rows.subjects
        store.observationsByGraph[graphID] = rows.observations
        store.subjectPositionsBySubject[id] = CatalogSubjectPosition(subjectID: id, gridX: 6, gridY: 0)
        return (store, model)
    }

    /// T-8 (AC-2.3, AC-2.4): Edit changes the term row in place, or adds one on the sentence's Citation.
    @Test func editConnectionUpdatesTheTermRow() async throws {
        let (store, model) = await termBridgeModel()
        await model.beginEditConnection(subjectID: "b9")
        var draft = try #require(model.sheet?.connectDraft)
        #expect(draft.termProperty.key == "role")
        #expect(draft.values.termID == "term-witness")
        #expect(draft.canConfirm == false)
        model.chooseConnectTerm("term-father")
        draft = try #require(model.sheet?.connectDraft)
        #expect(draft.canConfirm)
        #expect(await model.confirmConnect())
        #expect(model.sheet == nil)
        // A term edit says nothing.
        #expect(model.session.toasts.cards.isEmpty)
        let sent = store.script.calls(CoreMethod.updateObservation).map { $0.arguments(as: FakeUpdateObservationCall.self).observation }
        #expect(sent.map(\.id) == ["obs-b9-role"])
        #expect(sent.first?.ref == "OBS-obs-b9-role")
        #expect(sent.first?.valueTermID == "term-father")

        let (addStore, bare) = await termBridgeModel(withTerm: false)
        await bare.beginEditConnection(subjectID: "b8")
        #expect(bare.sheet?.connectDraft?.values.termID == "")
        bare.chooseConnectTerm("term-father")
        addStore.recordedCalls = []
        #expect(await bare.confirmConnect())
        #expect(addStore.recordedCalls.contains("addObservationsToCitation citationID=x observations=1"))
    }

    /// F-1: Edit on a sentence whose Citation cannot be found says so instead of doing nothing.
    @Test func editConnectionWithAGoneCitationSaysSo() async throws {
        let (store, model) = await termBridgeModel()
        let key = CatalogQueryKey.evidenceGraph(project: model.session.projectKey, graphId: graphID)
        var rows: EvidenceGraphRows = model.session.queryHandle(key)!.value!
        for index in rows.observations.indices where rows.observations[index].subjectID == "b9" {
            rows.observations[index].citationID = "gone"
        }
        model.session.setQueryValue(key, value: rows)
        store.observationsByGraph[graphID] = rows.observations
        await model.beginEditConnection(subjectID: "b9")
        #expect(model.sheet == nil)
        let toast = try #require(model.session.toasts.cards.first)
        #expect(toast.tone == .danger)
        #expect(toast.title == L10n.string(L10n.EvidenceGraph.connectFailedTitle))
        #expect(toast.message == L10n.string(L10n.Errors.citationsNotFound))
    }

    /// F-5 (CON-1): the Value sheet of a connection card's row names the connection's sentence.
    @Test func aBridgeValueSheetNamesItsSentence() async throws {
        let (_, model) = await termBridgeModel()
        let snapshot = try #require(model.currentSnapshot())
        let bridge = try #require(snapshot.bridge(id: "b9"))
        let expected = EvidenceBridgeEdgeSummary.sentence(for: bridge, in: snapshot, orders: model.session.nameFormat)
        #expect(!expected.isEmpty)
        #expect(model.sheetLabels(propertyID: "", subjectID: "b9").subject == expected)
    }

    /// F-6 (CON-2): Return on a selected connection edits its term; with no term it passes through.
    @Test func returnOnAConnectionEditsItsTerm() async throws {
        let (_, model) = await termBridgeModel()
        model.selectSubject(id: "b9")
        #expect(model.handleKey(.return, paletteHasFocus: false).handled)
        let opened = await waitUntil { model.sheet?.connectDraft != nil }
        #expect(opened)

        let (_, bare) = await bridgeRowModel()
        bare.selectSubject(id: "b2")
        #expect(bare.handleKey(.return, paletteHasFocus: false) == EvidenceGraphModel.KeyEffect())
        #expect(bare.sheet == nil)
    }

    /// T-9 (AC-2.1, AC-2.2): a sentence's menu lists Edit only when its rule has a term.
    @Test func sentenceMenuListsEditOnlyWithATerm() async {
        let withTerm = EvidenceRowMenu.items(target: .sentence(editsTerm: true)) { _ in }
        #expect(withTerm.map { L10n.string($0.title) } == ["Edit", "Move to Citation…"])
        #expect(EvidenceRowMenu.items(target: .sentence(editsTerm: false)) { _ in }.map { L10n.string($0.title) } == ["Move to Citation…"])
        var ran: [String] = []
        EvidenceRowMenu.items(target: .sentence(editsTerm: true)) { ran.append($0) }.forEach { $0.action() }
        #expect(ran == [EvidenceBridgeCard.editTermActionID, EvidenceBridgeCard.moveSentenceActionID])

        let (_, model) = await termBridgeModel()
        model.openRowMenu(secondaryClick("b9", EvidenceBridgeCard.sentenceActionID))
        #expect(model.rowMenu?.target == .sentence(editsTerm: true))
        let (_, location) = await bridgeRowModel()
        location.openRowMenu(secondaryClick("b2", EvidenceBridgeCard.sentenceActionID))
        #expect(location.rowMenu?.target == .sentence(editsTerm: false))
    }

    /// T-12 (AC-3.1, AC-3.2): Add property and a row's edit on a connection open the row in place.
    @Test func aBridgeRowOpensInPlace() async {
        let (store, model) = await bridgeRowModel()
        let note = property("prop-note", "note", "Note", "text")
        store.propertiesByProject[projectDir, default: []].append(note)
        store.subjectTypePropertiesByType["type-location"] = [CatalogSubjectTypeProperty(property: note, sortOrder: 0, locked: false)]
        seedFields(model.session, store: store)

        let add = model.performCardAction(subjectID: "b2", actionID: EvidenceSubjectCard.addPropertyActionID)
        #expect(add == nil)
        #expect(model.entry.liveSubjectID == "b2")
        model.entry.choose(propertyID: "prop-note")
        model.entry.setText("Near the mill", number: false)
        // The store holds the connection, so the write finds it.
        store.subjectsByGraph[graphID, default: []].append(CatalogSubject(
            id: "b2", ref: "LOC-2", sourceID: sourceID, subjectTypeID: "type-location", label: "At home", description: ""
        ))
        store.recordedCalls = []
        await model.entry.submit()
        #expect(store.recordedCalls.contains("addObservationsToCitation citationID=x observations=1"))
        // The row is open again on the connection, with nothing typed.
        #expect(model.entry.liveSubjectID == "b2")
        #expect(model.entry.step == .property)
        #expect(model.entry.draft.value?.values.propertyID == "")

        let edit = model.performCardAction(
            subjectID: "b2", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-role")
        )
        #expect(edit == nil)
        #expect(model.entry.editingObservationID == "obs-role")
        #expect(model.entry.liveSubjectID == "b2")
    }
}

private struct TestFailure: Error {}
