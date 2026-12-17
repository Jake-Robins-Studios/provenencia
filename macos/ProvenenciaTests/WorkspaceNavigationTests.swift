import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
@testable import Provenencia

@Suite(.tempFolders)
@MainActor
struct WorkspaceNavigationTests {
    private let projectUuid = "00000000-0000-7000-8000-0000000000aa"

    private func tempNavigationFile() throws -> URL {
        try TempFolders.historyFile()
    }

    /// A graph, composer or Promote entry follows its graph to the Source it moved to (D-17):
    /// the entry is corrected only against a cached row of the same graph on another Source,
    /// and the place's identity then differs, so it remounts once.
    @Test func correctingGraphSource() {
        func graph(_ id: String, on sourceID: String) -> CatalogEvidenceGraph {
            CatalogEvidenceGraph(id: id, ref: "GPH-\(id)", sourceID: sourceID, name: id, description: "", artifactIDs: [])
        }
        let canvas = WorkspaceLocation.evidenceGraph(sourceId: "s1", graphId: "g1", sourceTitle: "Census")
        let composer = WorkspaceLocation.evidenceGraph(sourceId: "s1", graphId: "g1", sourceTitle: "Census").showingComposer(citationID: nil, artifactID: "art-1")
        let promote = WorkspaceLocation.promote(
            sourceId: "s1", graphId: "g1", subjectId: "sub-1", kind: .person, ref: "CPR-1", title: nil, sourceTitle: "Census"
        )

        for location in [canvas, composer, promote] {
            let corrected = location.correctingGraphSource(graph("g1", on: "s2"))
            #expect(corrected?.sourceId == "s2")
            #expect(corrected?.sourceTitle == nil)
            #expect(corrected?.graphId == "g1")
            #expect(corrected?.sourceSurface == location.sourceSurface)
            // Unchanged: the same Source, no cached row, another graph's row.
            #expect(location.correctingGraphSource(graph("g1", on: "s1")) == nil)
            #expect(location.correctingGraphSource(nil) == nil)
            #expect(location.correctingGraphSource(graph("g9", on: "s2")) == nil)
        }
        #expect(WorkspaceLocation.sourcePage(sourceId: "s1").correctingGraphSource(graph("g1", on: "s2")) == nil)

        // The host observes the pending correction, not the graph's Source: two entries for G1 that
        // both name S1 (canvas, then composer) after G1 moved to S2 each get their own correction,
        // though the graph's Source is S2 for both. Only places that follow their graph's Source
        // have one.
        let registry = PlaceRegistry.standard
        let projectKey = ProjectKey(projectDir: "/tmp/pending-graph-source.provenencia")
        let moved = graph("g1", on: "s2")
        for location in [canvas, composer, promote] {
            let place = registry.resolve(location, project: projectKey)
            #expect(place?.pendingGraphSourceCorrection(for: location, graph: moved)?.sourceId == "s2")
            #expect(place?.pendingGraphSourceCorrection(for: location, graph: graph("g1", on: "s1")) == nil)
        }
        let page = WorkspaceLocation.sourcePage(sourceId: "s1")
        #expect(registry.resolve(page, project: projectKey)?.pendingGraphSourceCorrection(for: page, graph: moved) == nil)

        // The two Sources' locations of one graph mount as different places.
        let project = ProjectKey(projectDir: "/tmp/correct-graph-source.provenencia")
        func identity(_ location: WorkspaceLocation) -> String? {
            PlaceRegistry.standard.resolve(location, project: project)?.viewIdentity
        }
        for location in [canvas, composer, promote] {
            var moved = location
            moved.sourceId = "s2"
            #expect(identity(location) != nil)
            #expect(identity(location) != identity(moved))
        }
    }

    /// T-3 (D-3, AC-1.3, AC-2.5): a composer location names the Artifact and Citation the graph shows.
    @Test func composerLocationSelectsItsCitationOnTheGraph() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/composer-selects"), store: FakeStore())
        navigation.connect(to: session)
        let before = EvidenceGraphCitationMemory().selecting(citationID: "x", artifactID: "A")
        session.setGraphCitations(before, for: "g")

        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: "y", artifactID: "B"))
        #expect(session.graphCitations(for: "g").artifactID == "B")
        #expect(session.graphCitations(for: "g").citationByArtifact == ["A": "x", "B": "y"])

        // An Artifact alone shows it and keeps every selection.
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: nil, artifactID: "C"))
        #expect(session.graphCitations(for: "g").artifactID == "C")
        #expect(session.graphCitations(for: "g").citationByArtifact == ["A": "x", "B": "y"])

        // Neither changes nothing, and another graph's memory is not touched.
        let kept = session.graphCitations(for: "g")
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: nil, artifactID: nil))
        #expect(session.graphCitations(for: "g") == kept)
        #expect(session.graphCitations(for: "other") == EvidenceGraphCitationMemory())
    }

    /// A graph location pushed with an Artifact shows it in the Citations control and keeps every
    /// selection; Back to that entry leaves the Artifact the researcher switched to since.
    @Test func pushedGraphLocationShowsItsArtifact() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/graph-shows-artifact"), store: FakeStore())
        navigation.connect(to: session)
        session.setGraphCitations(EvidenceGraphCitationMemory().selecting(citationID: "x", artifactID: "A"), for: "g")

        navigation.go(to: .evidenceGraph(sourceId: "s", graphId: "g", artifactId: "B"))
        #expect(navigation.currentLocation.sourceSurface == .graph)
        #expect(session.graphCitations(for: "g").artifactID == "B")
        #expect(session.graphCitations(for: "g").citationByArtifact == ["A": "x"])

        navigation.go(to: .sourcePage(sourceId: "s"))
        session.setGraphCitations(session.graphCitations(for: "g").showing(artifactID: "C"), for: "g")
        navigation.goBack()
        #expect(session.graphCitations(for: "g").artifactID == "C")
    }

    /// T-4 (D-3, AC-1.6): Back to a composer entry puts its Citation on the graph again.
    @Test func backToAComposerEntryReselectsItsCitation() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/composer-back"), store: FakeStore())
        navigation.connect(to: session)
        navigation.go(to: .evidenceGraph(sourceId: "s", graphId: "g"))
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: "y", artifactID: "B"))
        navigation.go(to: .evidenceGraph(sourceId: "s", graphId: "g"))
        session.setGraphCitations(session.graphCitations(for: "g").selecting(citationID: "z", artifactID: "B"), for: "g")
        navigation.goBack()
        #expect(navigation.currentLocation.citationId == "y")
        #expect(session.graphCitations(for: "g").citationByArtifact["B"] == "y")
    }

    /// `followComposer` writes the open Citation and Artifact into its own entry in place.
    @Test func followComposerWritesOnlyItsOwnEntry() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: "c1", artifactID: "B"))
        let count = navigation.entryCount
        navigation.followComposer(citationID: "c1", artifactID: "B", graphID: "g")
        navigation.followComposer(citationID: "c2", artifactID: "B", graphID: "other")
        #expect(navigation.currentLocation.citationId == "c1")
        navigation.followComposer(citationID: "c2", artifactID: "C", graphID: "g")
        #expect(navigation.currentLocation.citationId == "c2")
        #expect(navigation.currentLocation.artifactId == "C")
        navigation.followComposer(citationID: "", artifactID: "C", graphID: "g")
        #expect(navigation.currentLocation.citationId == nil)
        #expect(navigation.entryCount == count)
        navigation.go(to: .evidenceGraph(sourceId: "s", graphId: "g"))
        navigation.followComposer(citationID: "c3", artifactID: "C", graphID: "g")
        #expect(navigation.currentLocation.sourceSurface == .graph)
        #expect(navigation.currentLocation.citationId == nil)
    }

    /// T-1 (D-8, AC-2.4): the two transforms swap the page of one graph and keep the rest.
    @Test func composerTransformsKeepTheGraph() {
        let cards = WorkspaceLocation.evidenceGraph(
            sourceId: "s", graphId: "g", subjectId: "sub-1", ref: "SRC-1", sourceTitle: "Census"
        )
        let composer = cards.showingComposer(citationID: "CIT-1", artifactID: "A1")
        #expect(composer.sourceSurface == .citationComposer)
        #expect(composer.sourceId == "s" && composer.graphId == "g" && composer.section == .sources)
        #expect(composer.citationId == "CIT-1" && composer.artifactId == "A1")
        #expect(composer.subjectId == nil)
        #expect(composer.sourceTitle == "Census" && composer.ref == "SRC-1" && composer.title == nil)

        let back = composer.showingCards()
        #expect(back.sourceSurface == .graph)
        #expect(back.artifactId == "A1")
        #expect(back.citationId == nil && back.subjectId == nil)
        #expect(back.sourceTitle == "Census" && back.ref == "SRC-1")

        // A blank Citation, and a Promote location is left as it is.
        #expect(cards.showingComposer(citationID: "", artifactID: "A1").citationId == nil)
        let promote = WorkspaceLocation.promote(
            sourceId: "s", graphId: "g", subjectId: "sub-1", kind: .person, ref: "CPR-1", title: nil, sourceTitle: "Census"
        )
        #expect(promote.showingCards() == promote)
        #expect(promote.showingComposer(citationID: "c", artifactID: "a") == promote)
    }

    /// T-6 (D-5, D-6, AC-3.2): a graph location that names a Subject asks its graph to open on it at every
    /// commit but an in-place rewrite of the entry shown.
    @Test func onlyMovesRequestTheOpeningSubject() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/open-requests"), store: FakeStore())
        navigation.connect(to: session)
        func request() -> EvidenceGraphOpenRequest { session.graphOpenRequest(for: "g") }
        #expect(request() == EvidenceGraphOpenRequest())

        let graph = WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g", subjectId: "sub-1")
        navigation.go(to: graph)
        #expect(request() == EvidenceGraphOpenRequest(subjectID: "sub-1", request: 1))
        // The same link again coalesces and asks again.
        navigation.go(to: graph)
        #expect(request().request == 2)
        // An in-place rewrite of the entry asks nothing.
        navigation.followArtifact("A1", graphID: "g")
        #expect(navigation.currentLocation.artifactId == "A1")
        #expect(request() == EvidenceGraphOpenRequest(subjectID: "sub-1", request: 2))
        // A Source correction remounts the graph, so it asks again.
        var corrected = navigation.currentLocation
        corrected.sourceId = "s2"
        navigation.replaceCurrent(with: corrected)
        #expect(request().request == 3)
        // Back to the entry asks again.
        navigation.go(to: .sectionRoot(.persons))
        navigation.goBack()
        #expect(request() == EvidenceGraphOpenRequest(subjectID: "sub-1", request: 4))
        // A location with no Subject clears the ask and counts no request; another graph is untouched.
        navigation.go(to: .evidenceGraph(sourceId: "s2", graphId: "g"))
        #expect(request() == EvidenceGraphOpenRequest(subjectID: nil, request: 4))
        #expect(session.graphOpenRequest(for: "other") == EvidenceGraphOpenRequest())

        // A composer arrival clears the Subject ask, so a cold mount on it replays nothing and Done keeps
        // the camera (AC-1.3); an in-place composer write leaves it as it is.
        navigation.go(to: graph)
        #expect(request() == EvidenceGraphOpenRequest(subjectID: "sub-1", request: 5))
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: "c1", artifactID: "A1"))
        #expect(request() == EvidenceGraphOpenRequest(subjectID: nil, request: 5))
        navigation.followComposer(citationID: "c2", artifactID: "A1", graphID: "g")
        #expect(request() == EvidenceGraphOpenRequest(subjectID: nil, request: 5))
    }

    /// A relaunch restores the graph's entry before the session is wired, so wiring asks for its Subject.
    @Test func aRestoredGraphLocationAsksForItsSubject() throws {
        let (first, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        first.go(to: .evidenceGraph(sourceId: "s1", graphId: "g1", subjectId: "sub-1"))
        let (relaunched, _) = try TempFolders.attachedNavigation(uuid: projectUuid, fileURL: url)
        #expect(relaunched.currentLocation.subjectId == "sub-1")
        let session = WorkspaceSession(projectKey: ProjectKey(projectDir: "/tmp/restored-graph"), store: FakeStore())
        relaunched.connect(to: session)
        #expect(session.graphOpenRequest(for: "g1").subjectID == "sub-1")
    }

    @Test func leavingAGonePageShowsTheNoticeAndRewritesTheEntry() throws {
        for notice in ["Gone", nil] as [String?] {
            let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
            navigation.go(to: .sectionRoot(.sources))
            navigation.go(to: .evidenceGraph(sourceId: "src-1", graphId: "g-x", sourceTitle: "Graph"))
            let session = WorkspaceSession(
                projectKey: ProjectKey(projectDir: "/tmp/leave-gone-page.provenencia"), store: FakeStore()
            )

            LeavesForSectionRoot.leave(notice: notice, navigation: navigation, session: session)

            #expect(navigation.currentLocation == .sectionRoot(.sources))
            let remembered = navigation.backJumpItems(limit: 100) + navigation.forwardJumpItems(limit: 100)
            #expect(!remembered.contains { $0.location.graphId == "g-x" })
            if let notice {
                #expect(session.toasts.cards == [ToastCard(.info, notice)])
            } else {
                #expect(session.toasts.cards.isEmpty)
            }
        }
    }

    @Test func eventsListAndDetailStayOffThePersonsPlace() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.events))
        navigation.go(to: .conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: "Fire at York"))
        #expect(navigation.currentLocation.section == .events)
        #expect(navigation.currentLocation.entityId == "evt-1")
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.events))
        #expect(navigation.currentLocation.section != .persons)
        navigation.goForward()
        #expect(navigation.currentLocation.entityId == "evt-1")
        #expect(navigation.currentLocation.section == .events)
        navigation.goBack()
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.sources))
    }

    @Test func replaceCurrentUpdatesTheEntryWithoutAPush() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.events))
        let before = navigation.entryCount
        var recorded: [WorkspaceLocation] = []
        navigation.onLocationCommit = { location, _ in recorded.append(location) }

        var next = WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .citationComposer)
        next.artifactId = "art-1"
        navigation.replaceCurrent(with: next)

        #expect(navigation.currentLocation == next)
        #expect(navigation.entryCount == before)
        #expect(recorded == [next])
        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation == next)
    }

    @Test func attachProjectSetsUuidAndCommitsSynchronously() throws {
        let (seed, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        seed.go(to: WorkspaceLocation.sectionRoot(.sources).withListSelection("s3"))

        let navigation = WorkspaceNavigation()
        var recorded: [WorkspaceLocation] = []
        navigation.onLocationCommit = { location, _ in recorded.append(location) }
        navigation.attachProject(uuid: projectUuid, fileURL: url)

        #expect(navigation.projectUuid == projectUuid)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.currentLocation.revisit.listSelection == "s3")
        #expect(recorded.count == 1)
        #expect(recorded[0].revisit.listSelection == "s3")

        navigation.attachProject(uuid: projectUuid, fileURL: url)
        #expect(recorded.count == 1)
    }

    @Test func defaultsToSources() {
        let navigation = WorkspaceNavigation()
        #expect(navigation.selectedSection == .sources)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
    }

    @Test func selectingEachSectionUpdatesLocation() {
        let navigation = WorkspaceNavigation()
        for section in WorkspaceSection.allCases {
            navigation.go(to: .sectionRoot(section))
            #expect(navigation.selectedSection == section)
            #expect(navigation.currentLocation == .sectionRoot(section))
        }
    }

    @Test func goPushesAndCoalescesIdentical() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.canGoBack)
        navigation.go(to: .sectionRoot(.metadata))
        // Identical to current — no second push; still one step back to Sources.
        #expect(navigation.canGoBack)
        #expect(!navigation.canGoForward)

        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", title: "A"))
        #expect(navigation.currentLocation.sourceId == "src-1")

        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", title: "Renamed"))
        // Title fluff must not push a second identical place.
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
    }

    @Test func goTruncatesForwardFromMiddle() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: .sectionRoot(.sourceTypes))
        navigation.go(to: .sectionRoot(.sources))
        navigation.goBack()
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(navigation.canGoForward)

        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-9"))
        #expect(!navigation.canGoForward)
        #expect(navigation.currentLocation.sourceId == "src-9")
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
    }

    @Test func backForwardAndJumpIndex() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author"))
        navigation.go(to: .sectionRoot(.sourceTypes))

        #expect(navigation.canGoBack)
        navigation.goBack()
        #expect(navigation.currentLocation.fieldId == "fld-1")
        navigation.goForward()
        #expect(navigation.currentLocation == .sectionRoot(.sourceTypes))

        navigation.go(toIndex: 0)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.canGoForward)
        navigation.go(toIndex: 2)
        #expect(navigation.currentLocation.fieldId == "fld-1")
    }

    @Test func persistRoundTripRestoresIndex() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", ref: "SRC-AAAA", title: "Deed"))
        navigation.go(to: WorkspaceLocation(section: .sourceTypes, typeId: "typ-1", title: "Deed book"))
        navigation.goBack()
        #expect(navigation.currentLocation.sourceId == "src-1")

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.sourceId == "src-1")
        #expect(reloaded.canGoBack)
        #expect(reloaded.canGoForward)
        reloaded.goForward()
        #expect(reloaded.currentLocation.typeId == "typ-1")
    }

    @Test func sourcesListAndPageRoundTrip() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-42", ref: "SRC-4242", title: "Census"))
        #expect(navigation.selectedSection == .sources)
        #expect(navigation.currentLocation.sourceId == "src-42")

        navigation.go(to: .sectionRoot(.sources))
        #expect(navigation.currentLocation.sourceId == nil)
        navigation.goBack()
        #expect(navigation.currentLocation.sourceId == "src-42")
    }

    @Test func vocabularySelectionPushAndRestore() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: WorkspaceLocation(section: .metadata, fieldId: "fld-9", title: "Place"))
        navigation.go(to: .sectionRoot(.sourceTypes))
        navigation.go(to: WorkspaceLocation(section: .sourceTypes, typeId: "typ-9", title: "Will"))

        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.sourceTypes))
        navigation.goBack()
        #expect(navigation.currentLocation.fieldId == "fld-9")
        navigation.goForward()
        navigation.goForward()
        #expect(navigation.currentLocation.typeId == "typ-9")
    }

    @Test func propertiesTwoLevelSelectionPushAndRestore() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.properties))
        navigation.go(to: WorkspaceLocation(section: .properties, subjectTypeKey: "person", title: "Person"))
        navigation.go(
            to: WorkspaceLocation(
                section: .properties,
                subjectTypeKey: "person",
                propertyId: "prop-name",
                title: "Name"
            )
        )
        navigation.go(to: .sectionRoot(.sources))

        navigation.goBack()
        #expect(navigation.selectedSection == .properties)
        #expect(navigation.currentLocation.subjectTypeKey == "person")
        #expect(navigation.currentLocation.propertyId == "prop-name")
        navigation.goBack()
        #expect(navigation.currentLocation.subjectTypeKey == "person")
        #expect(navigation.currentLocation.propertyId == nil)
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.properties))
        navigation.goForward()
        navigation.goForward()
        #expect(navigation.currentLocation.propertyId == "prop-name")

        // Category and property are both identity, so a strip change is its own entry
        // and title fluff still coalesces.
        #expect(
            WorkspaceLocation(section: .properties, subjectTypeKey: "person", propertyId: "prop-name")
                != WorkspaceLocation(section: .properties, propertyId: "prop-name")
        )
        #expect(
            WorkspaceLocation(section: .properties, subjectTypeKey: "person", propertyId: "prop-name", title: "A")
                == WorkspaceLocation(section: .properties, subjectTypeKey: "person", propertyId: "prop-name", title: "B")
        )

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.subjectTypeKey == "person")
        #expect(reloaded.currentLocation.propertyId == "prop-name")
    }

    @Test(arguments: [
        ("files", WorkspaceSection.sources),
        ("source-fields", WorkspaceSection.metadata),
        ("subject-fields", WorkspaceSection.properties),
    ])
    func retiredSectionIdsDecodeToTheirSection(id: String, section: WorkspaceSection) throws {
        let json = Data("""
        {"section":"\(id)"}
        """.utf8)
        let location = try JSONDecoder().decode(WorkspaceLocation.self, from: json)
        #expect(location == .sectionRoot(section))
        #expect(location.subjectTypeKey == nil)
        #expect(location.propertyId == nil)
        #expect(WorkspaceSection(id: id) == section)
    }

    @Test func currentSectionIdsRoundTrip() throws {
        for section in WorkspaceSection.allCases {
            #expect(WorkspaceSection(id: section.rawValue) == section)
            let data = try JSONEncoder().encode(WorkspaceLocation.sectionRoot(section))
            #expect(try JSONDecoder().decode(WorkspaceLocation.self, from: data) == .sectionRoot(section))
        }
        #expect(WorkspaceSection(id: "nope") == nil)
    }

    /// A history file saved before S9-07b keeps its entries and raises no
    /// "history couldn't load" reset.
    @Test func historyWithRetiredSectionIdsLoadsIntact() throws {
        let url = try tempNavigationFile()
        let json = """
        {"v":1,"projectUuid":"\(projectUuid)","index":1,"entries":[{"section":"source-fields"},{"section":"subject-fields"}]}
        """
        try Data(json.utf8).write(to: url)
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid, fileURL: url)
        #expect(navigation.lastHistoryIssue == nil)
        #expect(navigation.currentLocation == .sectionRoot(.properties))
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
    }

    @Test func engineLocationWithRetiredSectionIdResolves() {
        var proto = Provenencia_Engine_V1_WorkspaceLocation()
        proto.section = "source-fields"
        proto.fieldID = "fld-1"
        let location = GoStore.mapWorkspaceLocationFromProto(proto)
        #expect(location.section == .metadata)
        #expect(location.fieldId == "fld-1")
        proto.section = "metadata"
        #expect(GoStore.mapWorkspaceLocationFromProto(proto).section == .metadata)
    }

    @Test func missingEntityPruneRewritesCurrentEntry() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "gone", title: "Deleted"))
        navigation.fallbackToSectionRoot()
        #expect(navigation.currentLocation == .sectionRoot(.sources))

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation == .sectionRoot(.sources))
        #expect(reloaded.currentLocation.sourceId == nil)
    }

    @Test func locationEqualityIgnoresTitleAndRef() {
        let a = WorkspaceLocation(section: .sources, sourceId: "1", ref: "SRC-1", title: "Old")
        let b = WorkspaceLocation(section: .sources, sourceId: "1", ref: "SRC-2", title: "New")
        #expect(a == b)
        var scrolled = WorkspaceLocation.sectionRoot(.persons)
        scrolled.revisit.listSelection = "person-1"
        #expect(scrolled == .sectionRoot(.persons))
        #expect(a != WorkspaceLocation(section: .sources, sourceId: "2"))
        #expect(
            WorkspaceLocation.sourcePage(sourceId: "1")
                != WorkspaceLocation(section: .sources, sourceId: "1", graphId: "g-1", sourceSurface: .graph)
        )
    }

    @Test func legacyHistoryMissingSourceSurfaceDecodesAsPage() throws {
        let json = Data("""
        {"section":"sources","sourceId":"src-legacy","title":"Deed"}
        """.utf8)
        let location = try JSONDecoder().decode(WorkspaceLocation.self, from: json)
        #expect(location.sourceId == "src-legacy")
        #expect(location.sourceSurface == .page)
        #expect(location.title == "Deed")
        #expect(location.revisit.listSelection == nil)
    }

    /// T-12 (AC-1.5): canvas, composer and Promote locations keep their graph
    /// through the history file.
    @Test func graphLocationsRoundTripTheGraph() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .evidenceGraph(sourceId: "src-1", graphId: "g-1", sourceTitle: "Deed"))
        navigation.go(to: WorkspaceLocation.evidenceGraph(sourceId: "src-1", graphId: "g-1").showingComposer(citationID: nil, artifactID: nil))
        navigation.go(to: .promote(
            sourceId: "src-1", graphId: "g-1", subjectId: "sub-1", kind: .person,
            ref: "CPR-1", title: "James", sourceTitle: "Deed"
        ))
        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        for surface in [SourceSurface.promote, .citationComposer, .graph] {
            #expect(reloaded.currentLocation.sourceSurface == surface)
            #expect(reloaded.currentLocation.graphId == "g-1")
            #expect(reloaded.currentLocation.sourceId == "src-1")
            reloaded.goBack()
        }
    }

    /// T-12 (AC-1.6): history written before graph ids named a Source with a
    /// graph surface and no graph; it decodes as that Source's page.
    @Test func legacyGraphSurfaceWithoutGraphDecodesAsPage() throws {
        for surface in ["graph", "citationComposer", "promote"] {
            let json = Data("""
            {"section":"sources","sourceId":"src-legacy","subjectId":"sub-1","sourceSurface":"\(surface)"}
            """.utf8)
            let location = try JSONDecoder().decode(WorkspaceLocation.self, from: json)
            #expect(location.sourceSurface == .page, "\(surface)")
            #expect(location.sourceId == "src-legacy")
            #expect(location.graphId == nil)
        }
        let withGraph = try JSONDecoder().decode(WorkspaceLocation.self, from: Data("""
        {"section":"sources","sourceId":"src-1","graphId":"g-1","sourceSurface":"graph"}
        """.utf8))
        #expect(withGraph.sourceSurface == .graph)
    }

    /// T-23 (AC-1.6, D-11): every way a location is built applies the same rule.
    @Test func graphSurfaceWithoutGraphBecomesThePage() {
        for surface in [SourceSurface.graph, .citationComposer, .promote] {
            for graphId in [nil, ""] as [String?] {
                let location = WorkspaceLocation(
                    section: .sources, sourceId: "src-1", graphId: graphId, sourceSurface: surface
                )
                #expect(location.sourceSurface == .page)
                #expect(location.sourceId == "src-1")
            }
            #expect(
                WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: surface)
                    .sourceSurface == surface
            )
        }
        var proto = Provenencia_Engine_V1_WorkspaceLocation()
        proto.section = "sources"
        proto.sourceID = "src-1"
        proto.sourceSurface = "graph"
        let withoutGraph = GoStore.mapWorkspaceLocationFromProto(proto)
        #expect(withoutGraph.sourceSurface == .page)
        #expect(withoutGraph.sourceId == "src-1")
        proto.graphID = "g-1"
        let withGraph = GoStore.mapWorkspaceLocationFromProto(proto)
        #expect(withGraph.sourceSurface == .graph)
        #expect(withGraph.graphId == "g-1")
    }

    @Test func legacyHistoryMissingListSelectionDecodesAsNil() throws {
        let json = Data("""
        {"v":1,"projectUuid":"\(projectUuid)","index":0,"entries":[{"section":"persons"}]}
        """.utf8)
        let document = try JSONDecoder().decode(NavigationHistoryDocument.self, from: json)
        #expect(document.entries.count == 1)
        #expect(document.entries[0].revisit.listSelection == nil)
        #expect(document.entries[0] == .sectionRoot(.persons))
    }

    @Test func listSelectionRoundTrips() throws {
        var location = WorkspaceLocation.sectionRoot(.sources)
        location.revisit.listSelection = "src-1"
        let decoded = try JSONDecoder().decode(
            WorkspaceLocation.self,
            from: JSONEncoder().encode(location)
        )
        #expect(decoded.revisit.listSelection == "src-1")
        #expect(decoded == location)
    }

    /// T-1 (AC-2.5, AC-6.1, D-2): an open from a row writes the row onto the entry being left.
    @Test func sectionAnchorStampsTheEntryBeingLeft() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let anchor = try #require(ConclusionSectionAnchor(part: .family, id: "r-0-p2"))
        navigation.go(to: .conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada"))
        navigation.go(
            to: .conclusionDetail(.person, entityId: "p2", ref: "PER-2", title: "Bo"), from: anchor
        )
        #expect(navigation.currentLocation.entityId == "p2")
        #expect(navigation.currentLocation.revisit.sectionAnchor == nil)

        navigation.goBack()
        #expect(navigation.currentLocation.entityId == "p1")
        #expect(navigation.currentLocation.revisit.sectionAnchor == anchor)

        navigation.goForward()
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.sectionAnchor == anchor)

        navigation.go(to: .sectionRoot(.places))
        navigation.goBack()
        #expect(navigation.currentLocation.entityId == "p1")
        #expect(navigation.currentLocation.revisit.sectionAnchor == anchor)

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.revisit.sectionAnchor == anchor)

        // A row whose anchor cannot be built still opens its place and writes nothing.
        let (plain, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        plain.go(to: .conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada"))
        plain.go(to: .conclusionDetail(.person, entityId: "p2", ref: "PER-2", title: "Bo"), from: nil)
        #expect(plain.currentLocation.entityId == "p2")
        plain.goBack()
        #expect(plain.currentLocation.entityId == "p1")
        #expect(plain.currentLocation.revisit.sectionAnchor == nil)
    }

    /// T-2 (AC-6.2, D-1): the anchor is not identity and decodes leniently.
    @Test func sectionAnchorIsNotIdentityAndDecodesLeniently() throws {
        let plain = WorkspaceLocation.conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: nil)
        var anchored = plain
        anchored.revisit.sectionAnchor = ConclusionSectionAnchor(part: .family, id: "x")
        #expect(plain == anchored)

        for anchor in [
            ConclusionSectionAnchor(part: .family, id: "x"),
            ConclusionSectionAnchor(part: .timeline, id: "e-p", row: "e"),
        ] {
            var location = plain
            location.revisit.sectionAnchor = anchor
            let decoded = try JSONDecoder().decode(
                WorkspaceLocation.self, from: JSONEncoder().encode(location)
            )
            #expect(decoded.revisit.sectionAnchor == anchor)
        }

        for extra in [
            "",
            ",\"sectionAnchor\":{\"part\":\"zzz\",\"id\":\"x\"}",
            ",\"sectionAnchor\":{\"part\":\"family\",\"id\":\"\"}",
            ",\"sectionAnchor\":\"family:x\"",
        ] {
            let json = Data("{\"section\":\"persons\",\"entityId\":\"p1\"\(extra)}".utf8)
            let decoded = try JSONDecoder().decode(WorkspaceLocation.self, from: json)
            #expect(decoded.revisit.sectionAnchor == nil)
            #expect(decoded.entityId == "p1")
        }

        #expect(ConclusionSectionAnchor(part: .family, id: "") == nil)
        #expect(ConclusionSectionAnchor(part: .timeline, id: "c", row: "")?.row == nil)
    }

    /// T-4 (D-2): a visit to the place already open pushes nothing and writes no anchor.
    @Test func sectionAnchorSkipsACoalescedVisit() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let p1 = WorkspaceLocation.conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada")
        navigation.go(to: p1)
        let count = navigation.entryCount
        navigation.go(to: p1, from: ConclusionSectionAnchor(part: .family, id: "r-0-p1"))
        #expect(navigation.entryCount == count)
        #expect(navigation.currentLocation.revisit.sectionAnchor == nil)
    }

    // MARK: Revisit (S16-72)

    private func decoded(_ json: String) throws -> WorkspaceLocation {
        try JSONDecoder().decode(WorkspaceLocation.self, from: Data(json.utf8))
    }

    /// D-8, AC-1.1, AC-1.2: the y the page was left at is written on the entry being left, and Back reads it.
    @Test func theRevisitIsStampedOnTheEntryBeingLeft() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sourcePage(sourceId: "s1"))
        navigation.noteScrollOffset(600, arrival: navigation.arrival)
        navigation.go(to: .evidenceGraph(sourceId: "s1", graphId: "g1"))
        #expect(navigation.currentLocation.revisit.scrollOffset() == nil)

        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 600)
        navigation.goForward()
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 600)

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.revisit.scrollOffset() == 600)
    }

    /// D-8, AC-1.10: a section switch on one record page starts the new section clean and keeps the old
    /// section's y.
    @Test func aSectionSwitchKeepsTheOldYAndStartsTheNewOneClean() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let vitals = WorkspaceLocation.conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada")
        navigation.go(to: vitals)
        navigation.noteScrollOffset(900, arrival: navigation.arrival)
        navigation.go(to: navigation.currentLocation.withPageSection(.family))
        #expect(navigation.currentLocation.revisit.scrollOffset() == nil)
        navigation.noteScrollOffset(40, arrival: navigation.arrival)

        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 900)
        navigation.goForward()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 40)
    }

    /// Selecting another row of a page whose selected row is a place keeps the visit and its y; each
    /// entry keeps its own for Back.
    @Test(arguments: [WorkspaceSection.metadata, .properties])
    func selectingOnThePageKeepsItsScroll(section: WorkspaceSection) throws {
        func row(_ id: String) -> WorkspaceLocation {
            section == .metadata
                ? WorkspaceLocation(section: section, fieldId: id)
                : WorkspaceLocation(section: section, subjectTypeKey: "person", propertyId: id)
        }
        let (first, second) = (row("a"), row("b"))
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: first)
        navigation.noteScrollOffset(300, arrival: navigation.arrival)
        let arrival = navigation.arrival
        navigation.go(to: second)
        #expect(navigation.arrival == arrival)
        navigation.go(to: .sectionRoot(.persons))
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 300)
        navigation.noteScrollOffset(700, arrival: navigation.arrival)
        navigation.goBack()
        #expect(navigation.currentLocation == first)
        #expect(navigation.currentLocation.revisit.scrollOffset() == 300)
        navigation.goForward()
        #expect(navigation.currentLocation.revisit.scrollOffset() == 700)
    }

    /// A category of the Properties strip is another page: it opens at its top.
    @Test func aPropertiesCategoryStartsClean() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .properties, subjectTypeKey: "person", propertyId: "a"))
        navigation.noteScrollOffset(300, arrival: navigation.arrival)
        let arrival = navigation.arrival
        navigation.go(to: WorkspaceLocation(section: .properties, subjectTypeKey: "event"))
        #expect(navigation.arrival == arrival + 1)
        navigation.go(to: .sectionRoot(.persons))
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset() == nil)
    }

    /// D-8: a pushed location starts clean, whatever the copy it was built from held.
    @Test func aPushStartsClean() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        var carrying = WorkspaceLocation.conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada")
        carrying.revisit = WorkspaceRevisit(
            listSelection: "x", openSourceId: "s1", scrollOffsets: [PVScrollMemory.pageID: 5],
            sectionAnchor: ConclusionSectionAnchor(part: .family, id: "r-0-p2")
        )
        navigation.go(to: carrying)
        #expect(navigation.currentLocation.revisit == WorkspaceRevisit())

        let anchored = WorkspaceLocation.conclusionDetail(.person, entityId: "p2", ref: "PER-2", title: nil)
            .withPageSection(.family)
        var held = anchored
        held.revisit.sectionAnchor = ConclusionSectionAnchor(part: .family, id: "r-0-p2")
        navigation.go(to: held)
        #expect(navigation.currentLocation.revisit.sectionAnchor == nil)
    }

    /// D-7, D-8: a closing page's last note must not land on the next entry.
    @Test func aNoteOfAnotherArrivalIsDropped() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        let stale = navigation.arrival
        navigation.go(to: .sectionRoot(.places))
        navigation.noteScrollOffset(300, arrival: stale)
        navigation.noteScrollOffset(-5, arrival: navigation.arrival)
        navigation.noteScrollOffset(.infinity, arrival: navigation.arrival)
        navigation.go(to: .sectionRoot(.events))
        navigation.goBack()
        #expect(navigation.currentLocation.section == .places)
        #expect(navigation.currentLocation.revisit.scrollOffset() == nil)
    }

    /// D-7: a visit begins on an identity change and on any history move, not on a coalesced visit.
    @Test func arrivalCountsIdentityChangesAndHistoryMoves() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let start = navigation.arrival
        navigation.go(to: .sectionRoot(.persons))
        #expect(navigation.arrival == start + 1)
        navigation.go(to: .sectionRoot(.persons))
        navigation.replaceCurrent(with: .sectionRoot(.persons).withListSelection("p1"))
        #expect(navigation.arrival == start + 1)

        navigation.go(to: .sectionRoot(.places))
        navigation.goBack()
        #expect(navigation.arrival == start + 3)
        navigation.goForward()
        #expect(navigation.arrival == start + 4)
        navigation.go(toIndex: 0)
        #expect(navigation.arrival == start + 5)
        navigation.go(to: .sectionRoot(.events))
        #expect(navigation.arrival == start + 6)
        navigation.fallbackToSectionRoot()
        #expect(navigation.arrival == start + 6)
    }

    /// D-9, D-10: each scroll id's y round-trips; one that is not finite and non-negative is dropped; the
    /// 0.91 single key is not read; an unreadable map decodes as empty and the other keys are kept.
    @Test func scrollOffsetsRoundTripAndDecodeLeniently() throws {
        var location = WorkspaceLocation.sectionRoot(.persons)
        location.revisit = WorkspaceRevisit(scrollOffsets: [
            PVScrollMemory.pageID: 1800.5, "citationComposer.metadata": 40, "negative": -1, "nan": .nan,
        ])
        #expect(location.revisit.scrollOffsets == [PVScrollMemory.pageID: 1800.5, "citationComposer.metadata": 40])
        let data = try JSONEncoder().encode(location)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["scrollOffsets"] as? [String: Double] == ["page": 1800.5, "citationComposer.metadata": 40])
        let read = try JSONDecoder().decode(WorkspaceLocation.self, from: data).revisit
        #expect(read.scrollOffset() == 1800.5)
        #expect(read.scrollOffset("citationComposer.metadata") == 40)

        for unreadable in ["-1", #""far""#, "null", "[1]", #"{"page":"far"}"#, #"{"page":1e999}"#] {
            let read = try decoded(#"{"section":"persons","listScrollAnchor":"p1","scrollOffsets":\#(unreadable)}"#).revisit
            #expect(read == WorkspaceRevisit(listSelection: "p1"))
        }
        let old = try decoded(#"{"section":"persons","scrollOffset":4,"listScrollAnchor":"p1"}"#).revisit
        #expect(old == WorkspaceRevisit(listSelection: "p1"))
    }

    /// AC-3.1: two scroll views on one page keep their own y; noting one leaves the other's restore.
    @Test func twoScrollViewsKeepTheirOwnY() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let fields = "citationComposer.fields"
        let metadata = "citationComposer.metadata"
        navigation.go(to: .sectionRoot(.persons))
        navigation.noteScrollOffset(300, id: fields, arrival: navigation.arrival)
        navigation.noteScrollOffset(120, id: metadata, arrival: navigation.arrival)
        navigation.go(to: .sectionRoot(.places))
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.scrollOffset(fields) == 300)
        #expect(navigation.currentLocation.revisit.scrollOffset(metadata) == 120)

        let memory = navigation.scrollMemory
        #expect(memory.offset(fields) == 300)
        memory.note(fields, 310)
        #expect(memory.offset(fields) == nil)
        #expect(memory.offset(metadata) == 120)
    }

    /// A history file written before the Observation id left the location still reads: the key is ignored.
    @Test func anOldComposerEntryNamingAnObservationDecodes() throws {
        let read = try decoded(
            #"{"section":"sources","sourceId":"s","graphId":"g","citationId":"c","artifactId":"a","observationId":"o","sourceSurface":"citationComposer"}"#
        )
        #expect(read == WorkspaceLocation.evidenceGraph(sourceId: "s", graphId: "g").showingComposer(citationID: "c", artifactID: "a"))
        let data = try JSONEncoder().encode(read)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["observationId"] == nil)
    }

    /// The encoder is hand-kept: a field it misses would leave the history file without a word.
    @Test func everyFieldIsEncoded() throws {
        let location = WorkspaceLocation(
            section: .persons, sourceId: "s", graphId: "g", fieldId: "f", typeId: "t", subjectId: "sub",
            citationId: "c", artifactId: "a",
            subjectTypeKey: "person", propertyId: "p",
            entityId: "e", pageSection: .family, sourceSurface: .graph, promoteAll: true, ref: "PER-1",
            title: "Ada", sourceTitle: "Deed",
            revisit: WorkspaceRevisit(
                listSelection: "row", openSourceId: "s", scrollOffsets: [PVScrollMemory.pageID: 5],
                sectionAnchor: ConclusionSectionAnchor(part: .family, id: "r")
            )
        )
        let data = try JSONEncoder().encode(location)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let keys = WorkspaceLocation.CodingKeys.allCases.map(\.rawValue) + WorkspaceRevisit.CodingKeys.allCases.map(\.rawValue)
        #expect(Set(object.keys) == Set(keys))
        let read = try JSONDecoder().decode(WorkspaceLocation.self, from: data)
        #expect(read == location && read.ref == "PER-1" && read.title == "Ada" && read.sourceTitle == "Deed")
        var written = location.revisit
        written.openSourceId = nil
        #expect(read.revisit == written)
    }

    /// D-8, D-9, AC-2.2, AC-2.4, AC-2.5: the open Source is stamped on the Sources list root only, and
    /// never written to the file.
    @Test func theOpenSourceIsStampedOnTheSourcesListAndNeverWritten() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        var open: String? = "s2"
        navigation.openSourceProvider = { open }
        navigation.go(to: .sourcePage(sourceId: "s1"))
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.currentLocation.revisit.openSourceId == "s2")

        // Leaving with none open stamps none; leaving another place stamps no open Source.
        open = nil
        navigation.go(to: .sectionRoot(.persons))
        open = "s9"
        navigation.go(to: .sectionRoot(.places))
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.persons))
        #expect(navigation.currentLocation.revisit.openSourceId == nil)
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.currentLocation.revisit.openSourceId == nil)

        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(!text.contains("openSourceId"))
    }

    /// D-9: a file written before the revisit keeps its selection and its section anchor.
    @Test func oldFilesKeepTheirSelectionAndSectionAnchor() throws {
        let location = try decoded(
            #"{"section":"persons","listScrollAnchor":"person-1","sectionAnchor":{"part":"family","id":"x"}}"#
        )
        #expect(location.revisit.listSelection == "person-1")
        #expect(location.revisit.sectionAnchor == ConclusionSectionAnchor(part: .family, id: "x"))
        #expect(location.revisit.scrollOffset() == nil)

        var written = WorkspaceLocation.sectionRoot(.persons)
        written.revisit = location.revisit
        written.revisit.openSourceId = "s1"
        let object = try #require(
            try JSONSerialization.jsonObject(with: JSONEncoder().encode(written)) as? [String: Any]
        )
        #expect(object["listScrollAnchor"] as? String == "person-1")
        #expect(object["sectionAnchor"] is [String: Any])
        #expect(object["openSourceId"] == nil)
        #expect(object["revisit"] == nil)
    }

    /// D-8: a sort or filter change clears the selection, and the live y and open state stay.
    @Test func aCoalescedVisitClearsTheHeldSelection() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.noteListSelection("p1")
        navigation.noteScrollOffset(70, arrival: navigation.arrival)
        let arrival = navigation.arrival
        navigation.go(to: navigation.currentLocation.withListSelection(nil))
        #expect(navigation.listSelection == nil)
        #expect(navigation.arrival == arrival)

        navigation.go(to: .sectionRoot(.places))
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.listSelection == nil)
        #expect(navigation.currentLocation.revisit.scrollOffset() == 70)
    }

    /// D-8, AC-1.9: a quit writes the current page's y.
    @Test func flushWritesTheCurrentY() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.places))
        navigation.noteScrollOffset(700, arrival: navigation.arrival)
        navigation.flush()

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation == .sectionRoot(.places))
        #expect(reloaded.currentLocation.revisit.scrollOffset() == 700)
    }

    /// T-4 (AC-1.4, D-10): the Source types list is a list root, its page is not.
    @Test func sourceTypesListIsAListRoot() throws {
        #expect(WorkspaceLocation.sectionRoot(.sourceTypes).isListRoot)
        #expect(!WorkspaceLocation.sourceTypePage(typeId: "typ-1", title: "Census").isListRoot)
        #expect(!WorkspaceLocation.sectionRoot(.metadata).isListRoot)
    }

    @Test func notingListScrollDoesNotPushHistory() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        let count = navigation.entryCount
        navigation.noteListSelection("person-1")
        navigation.noteListSelection("person-2")
        #expect(navigation.entryCount == count)
        #expect(!navigation.canGoForward)
        #expect(navigation.currentLocation.revisit.listSelection == nil)
    }

    @Test func theListSelectionFollowsHistory() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        #expect(navigation.listSelection == nil)

        navigation.noteListSelection("person-1")
        #expect(navigation.listSelection == "person-1")

        // A coalesced visit (the sidebar's Persons again) clears the selection with no Back.
        navigation.go(to: .sectionRoot(.persons))
        #expect(navigation.listSelection == nil)

        navigation.noteListSelection("person-2")
        navigation.go(to: .sectionRoot(.events))
        #expect(navigation.listSelection == nil)
        navigation.goBack()
        #expect(navigation.listSelection == "person-2")
    }

    @Test func leavingAListStampsTheOutgoingEntry() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.noteListSelection("person-1")
        navigation.go(to: .conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada"))
        #expect(navigation.currentLocation.revisit.listSelection == nil)

        navigation.goBack()
        #expect(navigation.currentLocation.section == .persons)
        #expect(navigation.currentLocation.revisit.listSelection == "person-1")

        navigation.goForward()
        #expect(navigation.currentLocation.entityId == "p1")
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.listSelection == "person-1")

        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.revisit.listSelection == "person-1")
    }

    @Test func forwardAndJumpRestoreTheStampedAnchor() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.noteListSelection("person-1")
        navigation.goBack()
        navigation.goForward()
        #expect(navigation.currentLocation == .sectionRoot(.persons))
        #expect(navigation.currentLocation.revisit.listSelection == "person-1")

        navigation.noteListSelection("person-4")
        navigation.go(to: .sectionRoot(.places))
        let persons = try #require(
            navigation.backJumpItems(limit: 15).first { $0.location.section == .persons }
        )
        navigation.go(toIndex: persons.index)
        #expect(navigation.currentLocation == .sectionRoot(.persons))
        #expect(navigation.currentLocation.revisit.listSelection == "person-4")
    }

    @Test func revisitingAListWithoutASelectionClearsItAndDoesNotPush() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.noteListSelection("person-1")
        navigation.go(to: .conclusionDetail(.person, entityId: "p1", ref: "PER-1", title: "Ada"))
        navigation.goBack()
        #expect(navigation.currentLocation.revisit.listSelection == "person-1")
        let count = navigation.entryCount

        navigation.go(to: .sectionRoot(.persons))
        #expect(navigation.currentLocation.revisit.listSelection == nil)
        #expect(navigation.entryCount == count)
        #expect(navigation.canGoForward)

        navigation.goBack()
        navigation.goForward()
        #expect(navigation.currentLocation == .sectionRoot(.persons))
        #expect(navigation.currentLocation.revisit.listSelection == nil)
    }

    @Test func goToGraphIsDistinctPlaceFromPage() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation.sourcePage(sourceId: "src-1"))
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: .graph))
        #expect(navigation.currentLocation.sourceSurface == .graph)
        #expect(navigation.selectedSection == .sources)
        #expect(navigation.canGoBack)
        navigation.goBack()
        #expect(navigation.currentLocation.sourceSurface == .page)
        #expect(navigation.currentLocation.sourceId == "src-1")
    }

    @Test func goToCitationComposerRestoresSubjectId() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: .graph))
        navigation.go(
            to: WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                graphId: "g-1",
                subjectId: "sub-9",
                citationId: "cit-1",
                sourceSurface: .citationComposer,
                title: "Margt."
            )
        )
        #expect(navigation.currentLocation.sourceSurface == .citationComposer)
        #expect(navigation.currentLocation.subjectId == "sub-9")
        #expect(navigation.currentLocation.citationId == "cit-1")
        navigation.goBack()
        #expect(navigation.currentLocation.sourceSurface == .graph)
        #expect(navigation.currentLocation.subjectId == nil)
        #expect(
            WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                graphId: "g-1",
                subjectId: "sub-9",
                sourceSurface: .citationComposer
            ) != WorkspaceLocation(
                section: .sources,
                sourceId: "src-1",
                graphId: "g-1",
                subjectId: "sub-9",
                citationId: "cit-1",
                sourceSurface: .citationComposer
            )
        )
    }

    @Test func navigationFileNameStripsDashesAndBraces() {
        #expect(
            InstallPaths.navigationFileName(projectUuid: "{00000000-0000-7000-8000-0000000000AA}")
                == "000000000000700080000000000000aa.json"
        )
    }

    @Test func backJumpItemsNearestFirstAndCapped() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        // indices: 0 sources, 1 fields, 2 types, 3 source detail, 4 deep source — current at 4
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: .sectionRoot(.sourceTypes))
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-0"))
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", title: "Deep"))

        let back = navigation.backJumpItems(limit: 2)
        #expect(back.map(\.index) == [3, 2])
        #expect(back[0].location.sourceId == "src-0")
        #expect(back[1].location == .sectionRoot(.sourceTypes))

        let allBack = navigation.backJumpItems(limit: 15)
        #expect(allBack.map(\.index) == [3, 2, 1, 0])
    }

    @Test func forwardJumpItemsStackOrderAndCapped() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: .sectionRoot(.sourceTypes))
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-0"))
        navigation.goBack()
        navigation.goBack()
        // current at metadata (index 1); forward: types (2), source detail (3)
        #expect(navigation.currentLocation == .sectionRoot(.metadata))

        let forward = navigation.forwardJumpItems(limit: 1)
        #expect(forward.map(\.index) == [2])
        #expect(forward[0].location == .sectionRoot(.sourceTypes))

        let allForward = navigation.forwardJumpItems(limit: 15)
        #expect(allForward.map(\.index) == [2, 3])
        #expect(allForward[1].location.sourceId == "src-0")
    }

    @Test func jumpItemsEmptyAtStackEnds() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        #expect(navigation.backJumpItems().isEmpty)
        #expect(navigation.forwardJumpItems().isEmpty)

        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.forwardJumpItems().isEmpty)
        #expect(navigation.backJumpItems().map(\.index) == [0])
    }

    @Test func corruptJSONFallsBackAndReportsLoadIssue() throws {
        let url = try tempNavigationFile()
        try Data("{not-json".utf8).write(to: url)

        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid, fileURL: url)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(!navigation.canGoBack)
        #expect(navigation.lastHistoryIssue == .loadFailed)

        navigation.acknowledgeHistoryIssue()
        #expect(navigation.lastHistoryIssue == nil)
    }

    @Test func unwritablePathReportsPersistIssue() throws {
        let dir = try TempFolders.makeFolder()
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o555],
            ofItemAtPath: dir.path
        )
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o755],
                ofItemAtPath: dir.path
            )
        }

        let url = dir.appendingPathComponent("history.json", isDirectory: false)
        let navigation = WorkspaceNavigation()
        navigation.attachProject(uuid: projectUuid, fileURL: url)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.lastHistoryIssue == .persistFailed)

        navigation.acknowledgeHistoryIssue()
        #expect(navigation.lastHistoryIssue == nil)

        // In-memory navigation still works; further writes keep reporting.
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(navigation.lastHistoryIssue == .persistFailed)
    }

    @Test func missingHistoryFileDoesNotReportLoadIssue() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        #expect(navigation.lastHistoryIssue == nil)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
    }

    @Test func locationCommitOnGo() {
        let navigation = WorkspaceNavigation()
        var committed: [WorkspaceLocation] = []
        navigation.onLocationCommit = { location, _ in committed.append(location) }

        navigation.go(to: .sectionRoot(.metadata))
        #expect(committed == [.sectionRoot(.metadata)])
    }

    @Test func locationCommitOnAttachProjectRestore() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: WorkspaceLocation(section: .sources, sourceId: "src-1", title: "Deed"))
        navigation.go(to: WorkspaceLocation(section: .sourceTypes, typeId: "typ-1", title: "Book"))
        navigation.goBack()

        var committed: [WorkspaceLocation] = []
        let reloaded = WorkspaceNavigation()
        reloaded.onLocationCommit = { location, _ in committed.append(location) }
        reloaded.attachProject(uuid: projectUuid, fileURL: url)

        #expect(committed.count == 1)
        #expect(committed[0].sourceId == "src-1")
    }

    @Test func locationCommitOnBackForward() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        var committed: [WorkspaceLocation] = []
        navigation.onLocationCommit = { location, _ in committed.append(location) }

        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: .sectionRoot(.sourceTypes))
        committed.removeAll()

        navigation.goBack()
        #expect(committed.last == .sectionRoot(.metadata))

        navigation.goForward()
        #expect(committed.last == .sectionRoot(.sourceTypes))

        committed.removeAll()
        navigation.go(toIndex: 0)
        #expect(committed.last == .sectionRoot(.sources))
    }

    /// T-6 (D-9, AC-2.1, AC-2.2).
    @Test func leaveCheckHoldsAndResumes() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        let asked = SelfAsker()
        navigation.leaveCheck.work.add(asked.holding)
        navigation.go(to: .sectionRoot(.metadata))
        #expect(navigation.currentLocation == .sectionRoot(.sources))
        #expect(navigation.leaveCheck.isHolding)
        #expect(navigation.leaveCheck.held == .location(.sectionRoot(.metadata)))
        asked.reply?.proceed()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(!navigation.leaveCheck.isHolding)
    }

    /// T-10 (AC-1.8, D-7).
    @Test func goAfterSaveOnlyFromThePage() throws {
        let page = WorkspaceLocation.sectionRoot(.metadata)
        let target = WorkspaceLocation.sectionRoot(.sources)
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: page)
        navigation.goAfterSave(from: page, to: target)
        #expect(navigation.currentLocation == target)

        navigation.go(to: .sectionRoot(.sourceTypes))
        navigation.goAfterSave(from: page, to: target)
        #expect(navigation.currentLocation == .sectionRoot(.sourceTypes))

        navigation.go(to: page)
        var ran = 0
        let asked = SelfAsker()
        navigation.leaveCheck.work.add(asked.holding)
        navigation.go(to: .sectionRoot(.sourceTypes), onKeepEditing: { ran += 1 })
        #expect(navigation.leaveCheck.isHolding)
        navigation.goAfterSave(from: page, to: target)
        #expect(navigation.currentLocation == page)
        #expect(navigation.leaveCheck.held == .location(.sectionRoot(.sourceTypes)))
        asked.reply?.proceed()
        #expect(navigation.currentLocation == .sectionRoot(.sourceTypes))
        #expect(ran == 0)
    }

    @Test func leaveCheckCancelKeepsPlace() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        let asked = SelfAsker()
        navigation.leaveCheck.work.add(asked.holding)
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(navigation.leaveCheck.held == .back)
        asked.reply?.keepEditing()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(!navigation.leaveCheck.isHolding)
    }

    /// T-1 (D-4, D-5): a held in-place move asks like a move and leaves the entry alone until it runs.
    @Test func moveInPlaceAsksTheCheck() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        let location = navigation.currentLocation
        let draft = Draft("a draft")
        navigation.leaveCheck.work.add(draft.kind)
        var steps = 0

        #expect(!navigation.moveInPlace { steps += 1 })
        #expect(navigation.leaveCheck.held == .inPlace)
        #expect(navigation.currentLocation == location)
        #expect(steps == 0)
        navigation.leaveCheck.keepEditing(showing: true)
        #expect(steps == 0)
        #expect(draft.discards == 0)

        #expect(!navigation.moveInPlace { steps += 1 })
        navigation.leaveCheck.discard()
        #expect(draft.discards == 1)
        #expect(steps == 1)

        // A navigation asked while the move is held replaces it: the in-place step never runs.
        #expect(!navigation.moveInPlace { steps += 1 })
        navigation.goBack()
        #expect(navigation.leaveCheck.held == .back)
        navigation.leaveCheck.discard()
        #expect(steps == 1)
        navigation.go(to: .sectionRoot(.metadata))

        // Nothing unsaved: it runs now.
        draft.state = nil
        #expect(navigation.moveInPlace { steps += 1 })
        #expect(steps == 2)
        #expect(!navigation.leaveCheck.isHolding)
    }

    @Test func leaveCheckDoesNotHoldIdenticalLocation() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.leaveCheck.work.add(.asksItself(ask: { _ in true }))
        navigation.go(to: .sectionRoot(.sources))
        #expect(!navigation.leaveCheck.isHolding)
        #expect(navigation.currentLocation == .sectionRoot(.sources))
    }

    @Test func fallbackDoesNotAsk() throws {
        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.metadata))
        navigation.go(to: WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author"))
        #expect(navigation.currentLocation != .sectionRoot(.metadata))
        navigation.leaveCheck.work.add(.asked(PVUnsavedAsked(
            state: { .dirty }, label: { "a draft" }, discard: {}, show: {}, saveFailed: { false }
        )))
        navigation.fallbackToSectionRoot()
        #expect(navigation.currentLocation == .sectionRoot(.metadata))
        #expect(!navigation.leaveCheck.isHolding)
        #expect(navigation.leaveCheck.ask == nil)
    }

    // MARK: - Page sections

    private func person(_ section: ConclusionPageSection? = nil) -> WorkspaceLocation {
        .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Jane Doe", pageSection: section)
    }

    @Test func pageSectionPushAndRestore() throws {
        let (navigation, url) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.go(to: person())
        navigation.go(to: navigation.currentLocation.withPageSection(.family))
        navigation.go(to: navigation.currentLocation.withPageSection(.gallery))
        #expect(navigation.currentLocation.pageSection == .gallery)

        navigation.goBack()
        #expect(navigation.currentLocation.pageSection == .family)
        navigation.goBack()
        #expect(navigation.currentLocation.pageSection == nil)
        #expect(navigation.currentLocation.entityId == "per-1")
        navigation.goBack()
        #expect(navigation.currentLocation == .sectionRoot(.persons))

        navigation.goForward()
        navigation.goForward()
        navigation.go(to: navigation.currentLocation.withPageSection(.timeline))
        let reloaded = WorkspaceNavigation()
        reloaded.attachProject(uuid: projectUuid, fileURL: url)
        #expect(reloaded.currentLocation.pageSection == .timeline)
        #expect(reloaded.currentLocation.entityId == "per-1")
        #expect(reloaded.currentLocation.title == "Jane Doe")
    }

    @Test func firstSectionIsStoredAsNil() throws {
        let linked = person()
        #expect(person(.vitals) == linked)
        #expect(person(.vitals).pageSection == nil)
        #expect(person(.gallery).withPageSection(.vitals) == linked)
        #expect(person(.gallery).withPageSection(.vitals).pageSection == nil)

        let (navigation, _) = try TempFolders.attachedNavigation(uuid: projectUuid)
        navigation.go(to: .sectionRoot(.persons))
        navigation.go(to: linked)
        let before = navigation.entryCount
        navigation.go(to: person(.vitals))
        #expect(navigation.entryCount == before)
        navigation.go(to: person(.gallery))
        let after = navigation.entryCount
        navigation.go(to: person(.gallery))
        #expect(navigation.entryCount == after)
    }

    @Test func pageSectionIsIdentity() {
        #expect(person(.family) != person(.gallery))
        #expect(person(.family) != person())
        #expect(person(.family) == person(.family))
    }

    @Test func pageSectionOnlyWhereOffered() throws {
        let locations: [WorkspaceLocation] = [
            .conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: nil),
            .conclusionDetail(.place, entityId: "plc-1", ref: "PLC-1", title: nil),
            .sectionRoot(.persons),
        ]
        for location in locations {
            let changed = location.withPageSection(.family)
            #expect(changed.pageSection == nil)
            #expect(changed == location)
            let json = Data("""
            {"section":"\(location.section.rawValue)","entityId":"\(location.entityId ?? "")","pageSection":"family"}
            """.utf8)
            let decoded = try JSONDecoder().decode(WorkspaceLocation.self, from: json)
            #expect(decoded.pageSection == nil)
        }
        let built = WorkspaceLocation(section: .events, entityId: "evt-1", pageSection: .family)
        #expect(built.pageSection == nil)
    }

    @Test func legacyAndUnknownPageSectionDecodeAsTheFirst() throws {
        let legacy = Data("""
        {"section":"persons","entityId":"per-1","ref":"PER-1"}
        """.utf8)
        #expect(try JSONDecoder().decode(WorkspaceLocation.self, from: legacy).pageSection == nil)
        let unknown = Data("""
        {"section":"persons","entityId":"per-1","pageSection":"lineage"}
        """.utf8)
        let decoded = try JSONDecoder().decode(WorkspaceLocation.self, from: unknown)
        #expect(decoded.pageSection == nil)
        #expect(decoded.entityId == "per-1")
        let known = Data("""
        {"section":"persons","entityId":"per-1","pageSection":"gallery"}
        """.utf8)
        #expect(try JSONDecoder().decode(WorkspaceLocation.self, from: known).pageSection == .gallery)
    }

    @Test func openPageSectionIsTheStoredOrFirst() throws {
        #expect(person().openPageSection == .vitals)
        for section in ConclusionPageSection.allCases {
            #expect(person(section).openPageSection == section)
        }
        let unknown = Data("""
        {"section":"persons","entityId":"per-1","pageSection":"lineage"}
        """.utf8)
        #expect(try JSONDecoder().decode(WorkspaceLocation.self, from: unknown).openPageSection == .vitals)
        let none: [WorkspaceLocation] = [
            .conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: nil),
            .conclusionDetail(.place, entityId: "plc-1", ref: "PLC-1", title: nil),
            .sectionRoot(.persons),
        ]
        for location in none {
            #expect(location.openPageSection == nil)
        }
    }

    /// A history file written before the kinds shared one place restores to the same pages.
    @Test func storedRecordLocationsKeepTheirPlace() throws {
        func decode(_ json: String) throws -> WorkspaceLocation {
            try JSONDecoder().decode(WorkspaceLocation.self, from: Data(json.utf8))
        }
        let project = ProjectKey(projectDir: "/tmp/stored-record-locations.provenencia")
        func presentation(_ location: WorkspaceLocation) -> WorkspacePresentationID? {
            PlaceRegistry.standard.resolve(location, project: project)?.presentation
        }
        let person = try decode(#"{"section":"persons","entityId":"per-1","ref":"PER-1"}"#)
        #expect(person == .conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: nil))
        #expect(presentation(person) == .conclusionDetail(.person))
        #expect(presentation(try decode(#"{"section":"events"}"#)) == .conclusionList(.event))
        #expect(presentation(try decode(#"{"section":"places","entityId":"plc-1"}"#)) == .conclusionDetail(.place))
        #expect(presentation(try decode(#"{"section":"organizations","entityId":"org-1"}"#)) == .conclusionDetail(.organization))
        let sections = ["person": "persons", "event": "events", "place": "places", "organization": "organizations"]
        for kind in EvidencePrimaryKind.allCases {
            let data = try JSONEncoder().encode(WorkspaceLocation.conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil))
            let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            #expect(object["section"] as? String == sections[kind.rawValue], "\(kind)")
        }
    }

    @Test func sectionsOfferedPerKind() {
        #expect(ConclusionPageSection.offered(by: .persons) == [.vitals, .family, .timeline, .gallery, .sources])
        for section in [WorkspaceSection.events, .places, .organizations, .sources, .sourceTypes, .metadata, .properties] {
            #expect(ConclusionPageSection.offered(by: section).isEmpty)
        }
    }
}

/// The window's discard confirm binding: Keep editing is its closing, unless Discard is closing it.
@Suite
@MainActor
struct WorkspaceLeaveConfirmTests {
    @Test func confirmCancelKeepsEditing() {
        var kept = 0
        let ask: WorkspaceLeaveCheck.Ask? = WorkspaceLeaveCheck.Ask(labels: ["a draft"])
        let binding = WorkspaceLeaveConfirm.binding(pending: { ask }, keepEditing: { kept += 1 })
        #expect(binding.wrappedValue == ask)

        binding.wrappedValue = nil
        #expect(kept == 1)

        binding.wrappedValue = WorkspaceLeaveCheck.Ask(labels: ["a draft"])
        #expect(kept == 1)
    }

    @MainActor private final class Flag { var on = true }

    /// F-8: while Discard is closing the question, it reads as closed and its closing is not Keep editing.
    @Test func confirmDiscardingIsNotKeepEditing() {
        var kept = 0
        let discarding = Flag()
        let ask: WorkspaceLeaveCheck.Ask? = WorkspaceLeaveCheck.Ask(labels: ["a draft"])
        let binding = WorkspaceLeaveConfirm.binding(
            pending: { ask }, isDiscarding: { discarding.on }, keepEditing: { kept += 1 }
        )
        #expect(binding.wrappedValue == nil)
        binding.wrappedValue = nil
        #expect(kept == 0)
        discarding.on = false
        binding.wrappedValue = nil
        #expect(kept == 1)
    }
}

/// T-6 (D-9, AC-1.2, AC-2.5): Sign out asks the window's one leave check, and its confirm follows.
@Suite
@MainActor
struct LeaveCommandsListTests {
    @Test func signOutGoesThroughTheWindowsListAndQuestion() async {
        let folders = OnboardingFolders.previewWithProject()
        let project = folders.documentsDirectory.appendingPathComponent("Smith Family.provenencia")
        let store = FakeStore(identity: PreviewFixture.identity, activeProjectDir: project.path)
        let coordinators = WindowCoordinators(store: store, folders: folders, leaveCheck: .testing())
        let check = coordinators.leaveCheck
        let signOut = coordinators.leaveCommands.signOut
        await coordinators.model.load()
        #expect(coordinators.leaveCommands.closeProject.isAvailable)
        let baseline = check.work.entries.count

        // A page's entry lands on the window's list; the check's question adds none of its own.
        check.work.add(Draft().kind)
        signOut.run()
        #expect(check.ask != nil)
        #expect(check.work.entries.count == baseline + 1)

        // Discard runs Sign out's step: the model asks its confirm.
        check.discard()
        #expect(check.ask == nil)
        #expect(coordinators.model.signOutAsk != nil)
    }
}
