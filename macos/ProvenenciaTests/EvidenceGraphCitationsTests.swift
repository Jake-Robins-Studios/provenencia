import Foundation
import Testing
@testable import Provenencia

/// The Citations control's rules and model (S19-06): the selection, the shown Artifact, the
/// collapsed flag, the write-back into the current entry and the Add property location.
@Suite(.serialized)
@MainActor
struct EvidenceGraphCitationsTests {
    private let projectDir = ArtifactFileFixtures.uniqueProjectDir()
    private let sourceID = "src-1"
    private let graphID = "g-1"

    private func listed(
        _ id: String, ref: String? = nil, label: String = "", transcription: String = ""
    ) -> CatalogListedCitation {
        CatalogListedCitation(
            citation: CatalogCitation(
                id: id, ref: ref ?? "CIT-\(id)", artifactID: "P1", locatorJSON: "",
                transcription: transcription, description: label,
                transcriptionUncertain: false, transcriptionNote: ""
            ),
            observationCount: 0
        )
    }

    private func defaults() -> UserDefaults {
        let name = "pv-citations-\(UUID().uuidString)"
        let suite = UserDefaults(suiteName: name)!
        suite.removePersistentDomain(forName: name)
        return suite
    }

    private func makeSession() -> WorkspaceSession {
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: FakeStore())
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        return session
    }

    private func makeModel(session: WorkspaceSession, defaults: UserDefaults? = nil) -> EvidenceGraphModel {
        EvidenceGraphModel(
            graphID: graphID,
            sourceID: sourceID,
            session: session,
            store: FakeStore(),
            userID: "user-1",
            defaults: defaults ?? self.defaults()
        )
    }

    /// The graph links `linked`, in the Source page's order `artifacts`.
    private func seed(
        _ session: WorkspaceSession,
        artifacts: [CatalogArtifact],
        linked: [String],
        cover: String? = nil,
        counts: [String: Int] = [:]
    ) {
        let key = session.projectKey
        let source = CatalogSource(
            id: sourceID, ref: "SRC-1", sourceTypeID: "type-book", title: "Census", description: "",
            coverMode: cover == nil ? "" : "artifact", primaryArtifactID: cover ?? "", hasArtifact: true
        )
        session.setQueryValue(CatalogQueryKey.sourcesList(project: key), value: [source])
        session.setQueryValue(
            CatalogQueryKey.sourceWorkspace(project: key, sourceId: sourceID),
            value: CatalogSourceWorkspace(
                source: source, notes: [], metadata: [], artifacts: artifacts, credibility: nil
            )
        )
        session.setQueryValue(
            session.evidenceGraphsKey,
            value: [
                CatalogEvidenceGraph(
                    id: graphID, ref: "GPH-1", sourceID: sourceID, name: "Jones", description: "",
                    artifactIDs: linked
                ),
            ]
        )
        session.setQueryValue(CatalogQueryKey.citationCounts(project: key, graphId: graphID), value: counts)
    }

    private func seedList(_ session: WorkspaceSession, artifact: String, _ rows: [CatalogListedCitation]) {
        session.setQueryValue(
            CatalogQueryKey.citationsByArtifact(project: session.projectKey, graphId: graphID, artifactId: artifact),
            value: rows
        )
    }

    private var twoArtifacts: [CatalogArtifact] {
        [
            catalogFileArtifact("P1", sourceID: sourceID, label: "Page 23"),
            catalogArtifact("P2", sourceID: sourceID, label: "Notes"),
        ]
    }

    // MARK: Rules

    /// T-1 (AC-2.1, AC-2.2, AC-2.6, D-2).
    @Test func resolvedIDFollowsTheRule() {
        let a = listed("a"), b = listed("b")
        #expect(EvidenceGraphCitations.resolvedID(remembered: nil, listed: []) == nil)
        #expect(EvidenceGraphCitations.resolvedID(remembered: nil, listed: [a]) == "a")
        #expect(EvidenceGraphCitations.resolvedID(remembered: nil, listed: [a, b]) == "a")
        #expect(EvidenceGraphCitations.resolvedID(remembered: "b", listed: [a, b]) == "b")
        #expect(EvidenceGraphCitations.resolvedID(remembered: "x", listed: [a]) == "a")
        #expect(EvidenceGraphCitations.resolvedID(remembered: "x", listed: [a, b]) == "a")
        #expect(EvidenceGraphCitations.resolvedID(remembered: "b", listed: nil) == "b")
    }

    /// T-1 (D-4).
    @Test func selectingSetsTheArtifactAndItsCitation() {
        let memory = EvidenceGraphCitationMemory(artifactID: "A", citationByArtifact: ["B": "x", "A": "k"])
        let selected = memory.selecting(citationID: "y", artifactID: "B")
        #expect(selected.artifactID == "B")
        #expect(selected.citationByArtifact == ["B": "y", "A": "k"])
        let shown = selected.showing(artifactID: "A")
        #expect(shown.artifactID == "A")
        #expect(shown.citationByArtifact == selected.citationByArtifact)
    }

    // MARK: New, Edit and the menu (S19-07)

    /// T-12 (AC-1.1, AC-2.2).
    @Test func newAndEditLocations() {
        let session = makeSession()
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        seedList(session, artifact: "P1", [listed("cit-a"), listed("cit-b")])
        let model = makeModel(session: session)
        model.citations.selectCitation("cit-a")

        let new = model.newCitationLocation()
        #expect(new?.sourceSurface == .citationComposer)
        #expect(new?.sourceId == sourceID && new?.graphId == graphID)
        #expect(new?.artifactId == "P1")
        #expect(new?.subjectId == nil && new?.citationId == nil)
        #expect(new?.title == nil && new?.ref == nil)

        let edit = model.editCitationLocation("cit-b")
        #expect(edit?.artifactId == "P1")
        #expect(edit?.citationId == "cit-b")
        #expect(edit?.subjectId == nil)
        // Edit does not select: the composer's location does.
        #expect(model.citations.selectedCitationID == "cit-a")

        // No Artifact, no place.
        let bare = makeModel(session: makeSession())
        #expect(bare.newCitationLocation() == nil)
        #expect(bare.editCitationLocation("cit-a") == nil)
    }

    /// T-13 (AC-2.1, AC-2.9).
    @Test func menuItems() {
        var calls: [String] = []
        let items = CitationsMenu.items(
            citationID: "y",
            actions: CitationsMenu.Actions(
                edit: { calls.append("edit \($0)") },
                delete: { calls.append("delete \($0)") }
            )
        )
        #expect(items.map { L10n.string($0.title) } == ["Edit Citation", "Delete Citation…"])
        #expect(items.allSatisfy { $0.isEnabled })
        items.forEach { $0.action() }
        #expect(calls == ["edit y", "delete y"])
    }

    /// T-14 (AC-3.1, AC-3.3).
    @Test func listedTextCountsObservations() {
        func words(_ count: Int) -> String {
            let row = CatalogListedCitation(
                citation: listed("a").citation, observationCount: count
            )
            return CitationLineDisplay.listed(row).observationWords
        }
        #expect(words(12) == "12 observations")
        #expect(words(1) == "1 observation")
        #expect(words(0) == "No observations")
        let row = CatalogListedCitation(citation: listed("a").citation, observationCount: 12)
        #expect(CitationLineDisplay.listed(row).observationCount == 12)
    }

    /// T-4 (D-8).
    @Test func listedTextTrimsAndDropsEmptyLines() {
        let text = CitationLineDisplay.listed(listed("a", ref: "CIT-A", label: "  Hale ", transcription: "a\n\n b "))
        #expect(text == CitationLineDisplay.ListedText(
            ref: "CIT-A", label: "Hale", transcription: "a — b", firstLine: "a"
        ))
        let empty = CitationLineDisplay.listed(listed("b", ref: "CIT-B"))
        #expect(empty.label == "" && empty.transcription == "" && empty.firstLine == nil)
    }

    // MARK: Model

    /// T-3 (AC-1.2, AC-2.3, D-10).
    @Test func shownArtifactComesFromMemoryElseTheDefault() {
        let session = makeSession()
        seed(session, artifacts: twoArtifacts + [catalogFileArtifact("P3", sourceID: sourceID)],
             linked: ["P1", "P2", "P3"], counts: ["P1": 1, "P2": 3])
        session.setGraphCitations(
            EvidenceGraphCitationMemory(artifactID: "P3"), for: graphID
        )
        #expect(makeModel(session: session).citations.shownArtifactID == "P3")
        // A remembered Artifact that is gone falls back to the most-cited.
        session.setGraphCitations(EvidenceGraphCitationMemory(artifactID: "gone"), for: graphID)
        let model = makeModel(session: session)
        #expect(model.citations.shownArtifactID == "P2")
        // The fallback is shown, not remembered.
        #expect(model.citations.memory.artifactID == "gone")

        // A tie goes to the cover.
        let tied = makeSession()
        seed(tied, artifacts: twoArtifacts, linked: ["P1", "P2"], cover: "P2", counts: ["P1": 1, "P2": 1])
        #expect(makeModel(session: tied).citations.shownArtifactID == "P2")

        // Next at the end of the rows changes nothing.
        let ends = makeModel(session: tied)
        ends.citations.stepArtifact(by: 1)
        #expect(ends.citations.shownArtifactID == "P2")
        ends.citations.stepArtifact(by: -1)
        #expect(ends.citations.shownArtifactID == "P1")

        // No rows: nothing shown, nothing written.
        let bare = makeSession()
        let none = makeModel(session: bare)
        #expect(none.citations.shownArtifactID == "")
        none.citations.selectCitation("c1")
        none.citations.selectArtifact("P1")
        #expect(none.citations.memory == EvidenceGraphCitationMemory())
        #expect(bare.graphCitations(for: graphID) == EvidenceGraphCitationMemory())
        #expect(none.citations.selectedCitationID == nil)
    }

    /// T-2 (D-4).
    @Test func aSessionWriteReachesAMountedControl() {
        let session = makeSession()
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        seedList(session, artifact: "P1", [listed("cit-a"), listed("cit-b")])
        let model = makeModel(session: session)
        #expect(model.citations.selectedCitationID == "cit-a")
        session.setGraphCitations(
            EvidenceGraphCitationMemory().selecting(citationID: "cit-b", artifactID: "P1"), for: graphID
        )
        #expect(model.citations.selectedCitationID == "cit-b")
        #expect(model.citations.memory.artifactID == "P1")
    }

    /// T-12 (S19-14 D-16, AC-1.5): any Artifact's Citations are read and held by its own key; the
    /// shown Artifact's members call the same reads and are unchanged.
    @Test func listsAnyArtifactsCitations() async {
        let store = FakeStore()
        store.citationsByID["c-notes"] = CatalogCitation(
            id: "c-notes", ref: "CIT-NOTES", artifactID: "P2", locatorJSON: "", transcription: "",
            description: "", transcriptionUncertain: false, transcriptionNote: ""
        )
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
        session.apply(location: WorkspaceLocation(
            section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph
        ))
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        seedList(session, artifact: "P1", [listed("cit-a")])
        let model = makeModel(session: session)
        // The shown Artifact's own members read the same list and are unchanged.
        #expect(model.citations.shownArtifactID == "P1")
        #expect(model.citations.listedCitationsHandle?.value?.map(\.id) == ["cit-a"])
        #expect(model.citations.selectedCitationID == "cit-a")
        #expect(model.citations.listedCitationsHandle(artifactID: "P2") == nil)
        #expect(model.citations.listedCitationsHandle(artifactID: "") == nil)

        model.citations.warmCitations(artifactID: "P2")
        let key = CatalogQueryKey.citationsByArtifact(project: session.projectKey, graphId: graphID, artifactId: "P2")
        _ = await session.readyValue(key) as [CatalogListedCitation]?
        #expect(model.citations.listedCitationsHandle(artifactID: "P2")?.value?.map(\.id) == ["c-notes"])
    }

    /// T-5 (AC-1.1, AC-2.3, AC-2.4, AC-2.5, AC-2.7, D-9).
    @Test func selectionIsKeptPerArtifactAcrossModels() {
        let session = makeSession()
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        let b = listed("cit-b"), a = listed("cit-a"), c = listed("cit-c")
        seedList(session, artifact: "P1", [b, a])
        seedList(session, artifact: "P2", [c])

        let model = makeModel(session: session)
        #expect(model.citations.shownArtifactID == "P1")
        // The client keeps the engine's order.
        #expect(model.citations.listedCitationsHandle?.value?.map(\.id) == ["cit-b", "cit-a"])
        #expect(model.citations.selectedCitationID == "cit-b")

        model.citations.selectCitation("cit-a")
        #expect(model.citations.selectedCitationID == "cit-a")
        model.citations.selectArtifact("P2")
        #expect(model.citations.selectedCitationID == "cit-c")
        model.citations.selectArtifact("P1")
        #expect(model.citations.selectedCitationID == "cit-a")

        // Back, the composer's Done and a link remount the graph: a new model on the session.
        let again = makeModel(session: session)
        #expect(again.citations.shownArtifactID == "P1")
        #expect(again.citations.selectedCitationID == "cit-a")

        let before = session.graphCitations(for: graphID)
        again.citations.selectCitation("cit-a")
        #expect(session.graphCitations(for: graphID) == before)
        #expect(again.citations.selectedCitationID == "cit-a")

        // Deleted elsewhere, one left: the one left is selected.
        seedList(session, artifact: "P1", [b])
        #expect(again.citations.selectedCitationID == "cit-b")
    }

    /// T-6 (AC-4.1, AC-4.2).
    @Test func collapseIsKeptInDefaults() {
        let suite = defaults()
        let first = makeModel(session: makeSession(), defaults: suite)
        #expect(!first.citations.isCollapsed)
        first.citations.toggleCollapsed()
        #expect(first.citations.isCollapsed)
        let second = makeModel(session: makeSession(), defaults: suite)
        #expect(second.citations.isCollapsed)
        second.citations.toggleCollapsed()
        #expect(!makeModel(session: makeSession(), defaults: suite).citations.isCollapsed)
        #expect(!makeModel(session: makeSession(), defaults: defaults()).citations.isCollapsed)
    }

    // MARK: Following the Artifact

    private var graphLocation: WorkspaceLocation {
        WorkspaceLocation(section: .sources, sourceId: sourceID, graphId: graphID, sourceSurface: .graph)
    }

    /// T-8 (D-3).
    @Test func followArtifactWritesOnlyItsOwnEntry() {
        let navigation = WorkspaceNavigation()
        navigation.replaceCurrent(with: graphLocation)
        var adjusted = 0
        navigation.followArtifact("P2", surface: .graph, graphID: graphID) { _ in adjusted += 1 }
        #expect(navigation.currentLocation.artifactId == "P2")
        #expect(adjusted == 1)
        // The same Artifact is not a write.
        navigation.followArtifact("P2", surface: .graph, graphID: graphID) { _ in adjusted += 1 }
        #expect(adjusted == 1)
        // Another graph, or another place on this one, is left alone.
        navigation.followArtifact("P3", surface: .graph, graphID: "other") { _ in adjusted += 1 }
        navigation.followArtifact("P3", surface: .citationComposer, graphID: graphID) { _ in adjusted += 1 }
        #expect(navigation.currentLocation.artifactId == "P2")
        #expect(adjusted == 1)
        navigation.followArtifact("", surface: .graph, graphID: graphID)
        #expect(navigation.currentLocation.artifactId == nil)

        // The graph model waits for its rows: "" is not yet an answer.
        var entry = graphLocation
        entry.artifactId = "P9"
        navigation.replaceCurrent(with: entry)
        let model = makeModel(session: makeSession())
        model.citations.followShownArtifact(in: navigation)
        #expect(navigation.currentLocation.artifactId == "P9")

        let session = makeSession()
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        makeModel(session: session).citations.followShownArtifact(in: navigation)
        #expect(navigation.currentLocation.artifactId == "P1")
    }

    // MARK: Add property

    /// F-2: the list never passes the room the canvas leaves: eight rows at 330pt are capped, two
    /// rows are their natural height, and a tiny canvas leaves one row.
    @Test func listHeightNeverPassesTheRoomLeft() {
        let eight = EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 330, noticesBand: 72)
        let natural8 = CGFloat(8) * 56 + 7
        let natural2 = CGFloat(2) * 56 + 1
        #expect(eight < natural8)
        #expect(eight >= 56)
        #expect(EvidenceGraphCitationsControl.listHeight(rows: 2, compact: false, canvasHeight: 330, noticesBand: 72) == natural2)
        #expect(EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 100, noticesBand: 72) == 56)
        #expect(EvidenceGraphCitationsControl.listHeight(rows: 8, compact: true, canvasHeight: 100, noticesBand: 72) == 48)
        #expect(EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 2000, noticesBand: 72) == natural8)
    }

    /// F-12, USR-3: a taller notice below takes room from the list, which never drops below one row.
    @Test func listHeightGivesWayToATallNotice() {
        let short = EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 600, noticesBand: 72)
        let tall = EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 600, noticesBand: 120)
        #expect(tall < short)
        #expect(EvidenceGraphCitationsControl.listHeight(rows: 8, compact: false, canvasHeight: 600, noticesBand: 900) == 56)
    }

    /// T-10 (AC-3.1, AC-3.2, D-4, D-5).
    @Test func addPropertyLocationCarriesTheSelection() throws {
        let session = makeSession()
        seed(session, artifacts: twoArtifacts, linked: ["P1", "P2"])
        seedList(session, artifact: "P1", [listed("cit-1"), listed("cit-2")])
        let model = makeModel(session: session)

        // Several Citations and none remembered: the first is selected, and the composer opens on it.
        let first = try #require(model.locations.composerLocation(for: "s1"))
        #expect(first.artifactId == "P1")
        #expect(first.citationId == "cit-1")
        #expect(first.composerEntry == .addProperty)
        #expect(CitationComposerEntry(location: first) == .addProperty(
            sourceID: sourceID, graphID: graphID, subjectID: "s1", artifactID: "P1", citationID: "cit-1"
        ))

        model.citations.selectCitation("cit-2")
        let second = try #require(model.locations.composerLocation(for: "s1"))
        #expect(second.citationId == "cit-2")
        model.citations.selectCitation("cit-1")
        let location = try #require(model.locations.composerLocation(for: "s1"))
        #expect(location.citationId == "cit-1")
        #expect(location.composerEntry == .addProperty)
        let entry = try #require(CitationComposerEntry(location: location))
        #expect(entry == .addProperty(
            sourceID: sourceID, graphID: graphID, subjectID: "s1", artifactID: "P1", citationID: "cit-1"
        ))
        #expect(entry.citationID == "cit-1")
        #expect(entry.identityKey == CitationComposerEntry(location: first)?.identityKey)

        // History written before the key decodes as nil and parses as it did: a Citation and a
        // Subject open the Citation.
        let data = try JSONEncoder().encode(location)
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["composerEntry"] = nil
        let legacy = try JSONDecoder().decode(
            WorkspaceLocation.self, from: JSONSerialization.data(withJSONObject: object)
        )
        #expect(legacy.composerEntry == nil)
        #expect(CitationComposerEntry(location: legacy)?.citationID == "cit-1")
        if case .edit = CitationComposerEntry(location: legacy) {} else {
            Issue.record("a legacy location with a Citation parses as .edit")
        }
    }
}
