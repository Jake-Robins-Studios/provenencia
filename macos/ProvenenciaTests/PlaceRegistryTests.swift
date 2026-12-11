import Foundation
import Testing
@testable import Provenencia

@Suite
@MainActor
struct PlaceRegistryTests {
    private let project = ProjectKey(projectDir: "/tmp/place-registry.provenencia")
    private let registry = PlaceRegistry.standard

    private func resolve(_ location: WorkspaceLocation) -> ResolvedPlace? {
        registry.resolve(location, project: project)
    }

    @Test func resolvesSectionRoots() {
        let sources = resolve(.sectionRoot(.sources))
        #expect(sources?.presentation == .sourcesList)
        #expect(sources?.presentation == .sourcesList)
        #expect(sources?.queryKeys == [
            .sourcesList(project: project),
            .sourceTypesList(project: project),
            .evidenceGraphsList(project: project),
            .evidenceGraphProgress(project: project),
        ])

        let fields = resolve(.sectionRoot(.metadata))
        #expect(fields?.presentation == .metadata)
        #expect(fields?.presentation == .metadata)
        #expect(fields?.queryKeys == [.metadataFieldsList(project: project)])

        let types = resolve(.sectionRoot(.sourceTypes))
        #expect(types?.presentation == .sourceTypes)
        #expect(types?.presentation == .sourceTypes)
        #expect(types?.queryKeys == [.sourceTypesList(project: project)])

        let properties = resolve(.sectionRoot(.properties))
        #expect(properties?.presentation == .properties)
        #expect(properties?.presentation == .properties)
        #expect(properties?.queryKeys == [
            .propertiesWorkspace(project: project),
            .usedBy(project: project, kind: .property),
        ])
    }

    /// T-7 (D-1): the Citations control's composer location names an Artifact and nothing else.
    @Test func artifactOnlyComposerLocationIsTheComposer() {
        let blank = WorkspaceLocation.citationComposer(sourceId: "src-1", graphId: "g-1", artifactId: "art-1")
        #expect(resolve(blank)?.presentation == .sourceCitationComposer)
        #expect(resolve(blank)?.presentation == .sourceCitationComposer)
        #expect(resolve(blank)?.queryKeys.contains(
            .citationsByArtifact(project: project, graphId: "g-1", artifactId: "art-1")
        ) == true)
        #expect(resolve(.citationComposer(sourceId: "src-1", graphId: "g-1"))?.presentation != .sourceCitationComposer)
    }

    /// A composer location the entry cannot parse is no composer place: an empty Subject with no
    /// Citation or Artifact, and a Connect prefill missing its bridge.
    @Test func unparsableComposerLocationsAreNotTheComposer() {
        let emptySubject = WorkspaceLocation.citationComposer(sourceId: "src-1", graphId: "g-1", subjectId: "")
        #expect(resolve(emptySubject)?.presentation != .sourceCitationComposer)
        let partial = WorkspaceLocation.citationComposer(
            sourceId: "src-1", graphId: "g-1", connectFromSubjectId: "a", connectToSubjectId: "b"
        )
        #expect(CitationComposerEntry(location: partial) == nil)
        #expect(resolve(partial)?.presentation != .sourceCitationComposer)
    }

    @Test func resolvesSourceDetail() {
        let location = WorkspaceLocation(section: .sources, sourceId: "src-1", title: "Deed")
        let place = resolve(location)
        #expect(place?.presentation == .sourcePage)
        #expect(place?.presentation == .sourcePage)
        #expect(place?.queryKeys == [
            .sourceWorkspace(project: project, sourceId: "src-1"),
            .sourceTypesList(project: project),
            .metadataFieldsList(project: project),
            .credibilityGradesList(project: project),
            .evidenceGraphsList(project: project),
            .evidenceGraphProgress(project: project),
        ])
    }

    @Test func resolvesEvidenceGraphDistinctFromPage() {
        let page = WorkspaceLocation.sourcePage(sourceId: "src-1")
        let graph = WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: .graph)
        #expect(page != graph)

        let pagePlace = resolve(page)
        #expect(pagePlace?.presentation == .sourcePage)
        #expect(pagePlace?.presentation == .sourcePage)

        let graphPlace = resolve(graph)
        #expect(graphPlace?.presentation == .sourceGraph)
        #expect(graphPlace?.presentation == .sourceGraph)
        #expect(graphPlace?.queryKeys == [
            .evidenceGraph(project: project, graphId: "g-1"),
            .evidenceGraphPositions(project: project, graphId: "g-1"),
            .propertiesWorkspace(project: project),
            .connectRules(project: project),
            .sourcesList(project: project),
            .sourceWorkspace(project: project, sourceId: "src-1"),
            .citationCounts(project: project, graphId: "g-1"),
            .evidenceGraphsList(project: project),
        ])
    }

    /// T-7 (D-3): the shown Artifact's Citation list is a visible key of the graph place, and the
    /// Artifact is not part of the view's identity, so a write-back remounts nothing.
    @Test func graphPlaceListsTheShownArtifactsCitations() {
        let bare = WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: .graph)
        var shown = bare
        shown.artifactId = "P1"
        let list = CatalogQueryKey.citationsByArtifact(project: project, graphId: "g-1", artifactId: "P1")
        #expect(resolve(shown)?.queryKeys.contains(list) == true)
        #expect(resolve(bare)?.queryKeys.contains(list) == false)
        #expect(resolve(shown)?.queryKeys.last == list)
        #expect(resolve(shown)?.viewIdentity == resolve(bare)?.viewIdentity)

        var onSubject = bare
        onSubject.subjectId = "s-1"
        var shownOnSubject = onSubject
        shownOnSubject.artifactId = "P1"
        #expect(resolve(shownOnSubject)?.viewIdentity == resolve(onSubject)?.viewIdentity)
        #expect(resolve(shownOnSubject)?.queryKeys.contains(list) == true)
    }

    @Test func resolvesSourceTypesWithSelection() {
        let location = WorkspaceLocation(section: .sourceTypes, typeId: "typ-1", title: "Book")
        let place = resolve(location)
        #expect(place?.presentation == .sourceTypePage)
        #expect(place?.presentation == .sourceTypePage)
        #expect(place?.viewIdentity == "typ-1")
        #expect(place?.queryKeys == [
            .sourceTypesList(project: project),
            .metadataFieldsList(project: project),
            .typeSuggestions(project: project, typeId: "typ-1"),
        ])
    }

    @Test func metadataRowSamePlaceAsRoot() {
        let root = resolve(.sectionRoot(.metadata))
        let row = resolve(WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author"))

        #expect(root?.presentation == .metadata)
        #expect(row?.presentation == .metadata)
        #expect(root?.presentation == row?.presentation)
        #expect(root?.queryKeys == row?.queryKeys)
    }

    @Test func ignoresCrossSectionDeepIds() {
        let location = WorkspaceLocation(
            section: .metadata,
            sourceId: "src-stray",
            fieldId: "fld-1"
        )
        let place = resolve(location)
        #expect(place?.presentation == .metadata)
        #expect(place?.queryKeys == [.metadataFieldsList(project: project)])
    }

    @Test func queryKeysMatchDesignTable() {
        let cases: [(WorkspaceLocation, WorkspacePresentationID, [CatalogQueryKey])] = [
            (
                .promote(sourceId: "s1", graphId: "g-1", subjectId: "sub-1", kind: .person, ref: "CPR-1", title: "James", sourceTitle: nil),
                .sourcePromote,
                [
                    .evidenceGraph(project: project, graphId: "g-1"),
                    .sourcesList(project: project),
                    .sourceTypesList(project: project),
                    .propertiesWorkspace(project: project),
                    .connectRules(project: project),
                    .evidenceGraphsList(project: project),
                ]
            ),
            (
                .sectionRoot(.sources),
                .sourcesList,
                [
                    .sourcesList(project: project),
                    .sourceTypesList(project: project),
                    .evidenceGraphsList(project: project),
                    .evidenceGraphProgress(project: project),
                ]
            ),
            (
                WorkspaceLocation(section: .sources, sourceId: "s1"),
                .sourcePage,
                [
                    .sourceWorkspace(project: project, sourceId: "s1"),
                    .sourceTypesList(project: project),
                    .metadataFieldsList(project: project),
                    .credibilityGradesList(project: project),
                    .evidenceGraphsList(project: project),
                    .evidenceGraphProgress(project: project),
                ]
            ),
            (
                WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph),
                .sourceGraph,
                [
                    .evidenceGraph(project: project, graphId: "g-1"),
                    .evidenceGraphPositions(project: project, graphId: "g-1"),
                    .propertiesWorkspace(project: project),
                    .connectRules(project: project),
                    .sourcesList(project: project),
                    .sourceWorkspace(project: project, sourceId: "s1"),
                    .citationCounts(project: project, graphId: "g-1"),
                    .evidenceGraphsList(project: project),
                ]
            ),
            (
                WorkspaceLocation(
                    section: .sources,
                    sourceId: "s1",
                    graphId: "g-1",
                    subjectId: "sub-1",
                    sourceSurface: .citationComposer
                ),
                .sourceCitationComposer,
                [
                    .evidenceGraph(project: project, graphId: "g-1"),
                    .evidenceGraphPositions(project: project, graphId: "g-1"),
                    .propertiesWorkspace(project: project),
                    .connectRules(project: project),
                    .sourcesList(project: project),
                    .sourceWorkspace(project: project, sourceId: "s1"),
                    .sourceTypesList(project: project),
                    .citationCounts(project: project, graphId: "g-1"),
                    .evidenceGraphsList(project: project),
                    .metadataFieldsList(project: project),
                ]
            ),
            (
                .sectionRoot(.metadata),
                .metadata,
                [.metadataFieldsList(project: project)]
            ),
            (
                .sectionRoot(.sourceTypes),
                .sourceTypes,
                [.sourceTypesList(project: project)]
            ),
            (
                WorkspaceLocation(section: .sourceTypes, typeId: "t1"),
                .sourceTypePage,
                [
                    .sourceTypesList(project: project),
                    .metadataFieldsList(project: project),
                    .typeSuggestions(project: project, typeId: "t1"),
                ]
            ),
            (
                .sectionRoot(.properties),
                .properties,
                [.propertiesWorkspace(project: project), .usedBy(project: project, kind: .property)]
            ),
        ]

        for (location, expectedID, expectedKeys) in cases {
            let place = resolve(location)
            #expect(place?.presentation == expectedID)
            #expect(place?.queryKeys == expectedKeys)
        }
    }

    /// One location each presentation resolves from; the exhaustive switch names a new presentation.
    private func location(for presentation: WorkspacePresentationID) -> WorkspaceLocation {
        switch presentation {
        case .sourcesList: .sectionRoot(.sources)
        case .sourcePage: WorkspaceLocation.sourcePage(sourceId: "s1")
        case .sourceGraph: WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph)
        case .sourceCitationComposer:
            WorkspaceLocation(
                section: .sources,
                sourceId: "s1",
                graphId: "g-1",
                subjectId: "sub-1",
                sourceSurface: .citationComposer
            )
        case .sourcePromote:
            .promote(sourceId: "s1", graphId: "g-1", subjectId: "sub-1", kind: .person, ref: "CPR-1", title: nil, sourceTitle: nil)
        case .metadata: .sectionRoot(.metadata)
        case .sourceTypes: .sectionRoot(.sourceTypes)
        case .sourceTypePage: WorkspaceLocation(section: .sourceTypes, typeId: "t1")
        case .properties: .sectionRoot(.properties)
        case .conclusionList(let kind): .sectionRoot(kind.descriptor.section)
        case .conclusionDetail(let kind): .conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil)
        }
    }

    @Test func registryCoversEveryPresentation() {
        let registered = registry.allPresentations()
        #expect(Set(registered).count == registered.count)
        for kind in EvidencePrimaryKind.allCases {
            #expect(registered.contains(.conclusionList(kind)), "\(kind)")
            #expect(registered.contains(.conclusionDetail(kind)), "\(kind)")
        }
        for id in registered {
            let place = resolve(location(for: id))
            #expect(place?.presentation == id)
        }
    }

    /// Both places of each kind come from the kind list: its descriptor's section, its list key and its record key.
    @Test func conclusionPlacesComeFromTheKindList() {
        for kind in EvidencePrimaryKind.allCases {
            let list = resolve(.sectionRoot(kind.descriptor.section))
            #expect(list?.presentation == .conclusionList(kind), "\(kind)")
            #expect(list?.queryKeys == [.conclusionList(project: project, kind: kind)], "\(kind)")
            #expect(list?.viewIdentity == nil, "\(kind)")
            let detail = resolve(.conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil))
            #expect(detail?.presentation == .conclusionDetail(kind), "\(kind)")
            #expect(detail?.queryKeys == [.conclusionDetail(project: project, entityId: "e1")], "\(kind)")
            #expect(detail?.viewIdentity == "e1", "\(kind)")
        }
    }

    @Test func organizationsRootResolvesTheList() {
        let place = resolve(.sectionRoot(.organizations))
        #expect(place?.presentation == .conclusionList(.organization))
        #expect(place?.queryKeys == [.conclusionList(project: project, kind: .organization)])
        #expect(place?.viewIdentity == nil)
    }

    @Test func promoteWithoutSubjectFallsBackToTheSourcePage() {
        let location = WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .promote)
        #expect(resolve(location)?.presentation != .sourcePromote)
    }

    @Test func eventsListWarmsTheSummaryRead() {
        let place = resolve(.sectionRoot(.events))
        #expect(place?.presentation == .conclusionList(.event))
        #expect(place?.queryKeys == [.conclusionList(project: project, kind: .event)])
        let detail = resolve(.conclusionDetail(.event, entityId: "evt-1", ref: "EVT-1", title: "Fire at York"))
        #expect(detail?.presentation == .conclusionDetail(.event))
        #expect(detail?.queryKeys == [
            .conclusionDetail(project: project, entityId: "evt-1"),
        ])
        let persons = resolve(.sectionRoot(.persons))
        #expect(persons?.presentation == .conclusionList(.person))
    }

    @Test func personDetailOnFamilyWarmsTheFamily() {
        let family = resolve(WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Weber, Anna").withPageSection(.family))
        #expect(family?.presentation == .conclusionDetail(.person))
        #expect(family?.queryKeys == [
            .conclusionDetail(project: project, entityId: "per-1"),
            .personFamily(project: project, entityId: "per-1"),
        ])
        let vitals = resolve(.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Weber, Anna"))
        #expect(vitals?.queryKeys == [.conclusionDetail(project: project, entityId: "per-1")])
    }

    @Test func personDetailOnTimelineWarmsTheTimeline() {
        let timeline = resolve(WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Weber, Anna").withPageSection(.timeline))
        #expect(timeline?.presentation == .conclusionDetail(.person))
        #expect(timeline?.queryKeys == [
            .conclusionDetail(project: project, entityId: "per-1"),
            .personEvents(project: project, entityId: "per-1"),
        ])
    }

    @Test func personDetailOnSourcesWarmsTheRecordLinks() {
        let sources = resolve(WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Weber, Anna").withPageSection(.sources))
        #expect(sources?.presentation == .conclusionDetail(.person))
        #expect(sources?.queryKeys == [
            .conclusionDetail(project: project, entityId: "per-1"),
            .personClaims(project: project, entityId: "per-1"),
            .personRecordLinks(project: project, entityId: "per-1"),
            .sourceTypesList(project: project),
        ])
    }

    /// While the first section (Vitals) reads nothing, the stored-nil case passes whether the
    /// place resolves `openPageSection` or the raw `pageSection`; the first PR that gives the
    /// first section a read must add that case's own key to this test's expectation, which then
    /// fails against the raw `pageSection`.
    @Test func personDetailWarmsEveryReadOfTheOpenSection() throws {
        let sections: [ConclusionPageSection?] = [nil] + ConclusionPageSection.allCases
        for section in sections {
            let location = WorkspaceLocation.conclusionDetail(.person, entityId: "per-1", ref: "PER-1", title: "Weber, Anna")
                .withPageSection(section)
            let open = try #require(location.openPageSection)
            #expect(resolve(location)?.queryKeys
                == [.conclusionDetail(project: project, entityId: "per-1")]
                + open.reads(project: project, entityId: "per-1").filter(\.role.warmsWithPlace).map(\.key))
        }
    }

    @Test func placesListWarmsTheSummaryRead() {
        let place = resolve(.sectionRoot(.places))
        #expect(place?.presentation == .conclusionList(.place))
        #expect(place?.queryKeys == [.conclusionList(project: project, kind: .place)])
        let detail = resolve(.conclusionDetail(.place, entityId: "plc-1", ref: "PLC-1", title: "York"))
        #expect(detail?.presentation == .conclusionDetail(.place))
        #expect(detail?.queryKeys == [.conclusionDetail(project: project, entityId: "plc-1")])
    }

    @Test func organizationDetailResolvesItsPlace() {
        let detail = resolve(.conclusionDetail(.organization, entityId: "e1", ref: "ORG-1", title: "Smith"))
        #expect(detail?.presentation == .conclusionDetail(.organization))
        #expect(detail?.presentation == .conclusionDetail(.organization))
        #expect(detail?.queryKeys == [.conclusionDetail(project: project, entityId: "e1")])
        #expect(detail?.viewIdentity == "e1")
    }

    @Test func viewIdentityResetsOnTheViewsOwnId() {
        func identity(_ location: WorkspaceLocation) -> String? {
            resolve(location)?.viewIdentity
        }
        let graphA = WorkspaceLocation.evidenceGraph(sourceId: "src-1", graphId: "g-a", title: "A")
        let graphB = WorkspaceLocation.evidenceGraph(sourceId: "src-1", graphId: "g-b", title: "B")
        #expect(identity(graphA) == "src-1#g-a")
        #expect(identity(graphB) == "src-1#g-b")
        // The view is built from the Subject the graph opens on.
        var graphOnS1 = graphA
        graphOnS1.subjectId = "s1"
        var graphOnS2 = graphA
        graphOnS2.subjectId = "s2"
        #expect(Set([identity(graphA), identity(graphOnS1), identity(graphOnS2)]).count == 3)

        #expect(identity(WorkspaceLocation(section: .sources, sourceId: "src-1", title: "A")) == "src-1")
        #expect(identity(WorkspaceLocation(section: .sources, sourceId: "src-2", title: "B")) == "src-2")

        let composer = WorkspaceLocation(
            section: .sources,
            sourceId: "s1",
            graphId: "g-1",
            citationId: "cit-1",
            artifactId: "art-0",
            sourceSurface: .citationComposer,
            ref: "CIT-AAAAA",
            title: "CIT-AAAAA"
        )
        #expect(identity(composer) != nil)
        #expect(identity(composer) == CitationComposerEntry(location: composer)?.identityKey)
        // Switching Artifacts rewrites the location in place and does not remount.
        var otherArtifact = composer
        otherArtifact.artifactId = "art-1"
        #expect(identity(otherArtifact) == identity(composer))

        let promote = WorkspaceLocation.promote(
            sourceId: "src-1", graphId: "g-1", subjectId: "sub-1", kind: .event, ref: "CEV-1", title: nil, sourceTitle: nil
        )
        #expect(identity(promote) != nil)
        #expect(identity(promote) == PromoteEntry(location: promote)?.identityKey)

        #expect(identity(.conclusionDetail(.person, entityId: "e1", ref: "PER-1", title: "Ann")) == "e1")
        #expect(identity(.conclusionDetail(.event, entityId: "e1", ref: "EVT-1", title: "Fire")) == "e1")
        #expect(identity(.conclusionDetail(.place, entityId: "e1", ref: "PLC-1", title: "York")) == "e1")
        #expect(identity(.conclusionDetail(.organization, entityId: "e1", ref: "ORG-1", title: "Smith")) == "e1")

        #expect(identity(WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author")) == nil)
        #expect(identity(WorkspaceLocation(section: .sourceTypes, typeId: "typ-1", title: "Book")) == "typ-1")
        #expect(identity(.sectionRoot(.sourceTypes)) == nil)
        #expect(identity(.sectionRoot(.sources)) == nil)
        #expect(identity(.sectionRoot(.properties)) == nil)
    }

    @Test func citationJumpResolvesComposerWithoutSubjectId() {
        let location = WorkspaceLocation(
            section: .sources,
            sourceId: "s1",
            graphId: "g-1",
            citationId: "cit-1",
            artifactId: "art-0",
            sourceSurface: .citationComposer,
            ref: "CIT-AAAAA",
            title: "CIT-AAAAA"
        )
        let place = resolve(location)
        #expect(place?.presentation == .sourceCitationComposer)
        #expect(place?.presentation == .sourceCitationComposer)
        #expect(CitationComposerEntry(location: location)?.citationID == "cit-1")
        #expect(CitationComposerEntry(location: location)?.subjectID == "")
    }

    @Test func connectPrefillResolvesComposerWithoutSubjectId() {
        let location = WorkspaceLocation(
            section: .sources,
            sourceId: "s1",
            graphId: "g-1",
            connectFromSubjectId: "p1",
            connectToSubjectId: "e1",
            connectBridgeTypeKey: "participation",
            sourceSurface: .citationComposer,
            title: "Margt. participated as Witness at Birth"
        )
        #expect(location.isConnectPrefill)
        let place = resolve(location)
        #expect(place?.presentation == .sourceCitationComposer)
        #expect(place?.presentation == .sourceCitationComposer)

        let decoded = try? JSONDecoder().decode(
            WorkspaceLocation.self,
            from: JSONEncoder().encode(location)
        )
        #expect(decoded == location)
        #expect(decoded?.connectFromSubjectId == "p1")
    }

    @Test func pencilLocationRoundTripsArtifactAndObservation() {
        let location = WorkspaceLocation(
            section: .sources,
            sourceId: "s1",
            graphId: "g-1",
            subjectId: "sub-1",
            citationId: "cit-1",
            artifactId: "art-0",
            observationId: "obs-9",
            sourceSurface: .citationComposer
        )
        let decoded = try? JSONDecoder().decode(
            WorkspaceLocation.self,
            from: JSONEncoder().encode(location)
        )
        #expect(decoded == location)
        #expect(decoded?.artifactId == "art-0")
        #expect(decoded?.observationId == "obs-9")
        #expect(CitationComposerEntry(location: location)?.observationID == "obs-9")
        let place = resolve(location)
        #expect(place?.queryKeys.contains(
            .citationsByArtifact(project: project, graphId: "g-1", artifactId: "art-0")
        ) == true)
    }
}
