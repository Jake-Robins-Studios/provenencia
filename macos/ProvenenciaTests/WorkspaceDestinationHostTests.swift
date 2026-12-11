import Foundation
import Testing
@testable import Provenencia

@MainActor
struct WorkspaceDestinationHostTests {
    private let projectDir = "/tmp/workspace-destination-host.provenencia"

    private func presentation(for location: WorkspaceLocation) -> WorkspacePresentationID {
        WorkspaceDestinationHost.place(for: location, projectDir: projectDir)?.presentation ?? .sourcesList
    }

    @Test func presentationSourcesRoot() {
        #expect(presentation(for: .sectionRoot(.sources)) == .sourcesList)
    }

    @Test func presentationSourceDetail() {
        #expect(
            presentation(for: WorkspaceLocation(section: .sources, sourceId: "src-1", title: "Deed"))
                == .sourcePage
        )
    }

    @Test func presentationEvidenceGraph() {
        #expect(
            presentation(
                for: WorkspaceLocation(section: .sources, sourceId: "src-1", graphId: "g-1", sourceSurface: .graph)
            ) == .sourceGraph
        )
    }

    @Test func presentationPromote() {
        let location = WorkspaceLocation.promote(
            sourceId: "src-1", graphId: "g-1", subjectId: "sub-1", kind: .event, ref: "CEV-1", title: nil, sourceTitle: nil
        )
        #expect(presentation(for: location) == .sourcePromote)
    }

    @Test func presentationCitationComposer() {
        #expect(
            presentation(
                for: WorkspaceLocation(
                    section: .sources,
                    sourceId: "src-1",
                    graphId: "g-1",
                    subjectId: "sub-1",
                    sourceSurface: .citationComposer
                )
            ) == .sourceCitationComposer
        )
    }

    @Test func presentationCitationJumpComposer() {
        #expect(
            presentation(
                for: WorkspaceLocation(
                    section: .sources,
                    sourceId: "src-1",
                    graphId: "g-1",
                    citationId: "cit-1",
                    artifactId: "art-0",
                    sourceSurface: .citationComposer
                )
            ) == .sourceCitationComposer
        )
    }

    @Test func presentationConnectPrefillComposer() {
        #expect(
            presentation(
                for: WorkspaceLocation(
                    section: .sources,
                    sourceId: "src-1",
                    graphId: "g-1",
                    connectFromSubjectId: "p1",
                    connectToSubjectId: "e1",
                    connectBridgeTypeKey: "participation",
                    sourceSurface: .citationComposer
                )
            ) == .sourceCitationComposer
        )
    }

    @Test func presentationMetadataRootAndRow() {
        #expect(presentation(for: .sectionRoot(.metadata)) == .metadata)
        #expect(
            presentation(for: WorkspaceLocation(section: .metadata, fieldId: "fld-1", title: "Author"))
                == .metadata
        )
    }

    @Test func presentationSourceTypesRootAndRow() {
        #expect(presentation(for: .sectionRoot(.sourceTypes)) == .sourceTypes)
        #expect(
            presentation(for: WorkspaceLocation(section: .sourceTypes, typeId: "typ-1", title: "Book"))
                == .sourceTypePage
        )
    }

    @Test func presentationProperties() {
        #expect(presentation(for: .sectionRoot(.properties)) == .properties)
    }

    @Test func conclusionPresentationsHaveOwnKinds() {
        for kind in EvidencePrimaryKind.allCases {
            #expect(presentation(for: .sectionRoot(kind.descriptor.section)) == .conclusionList(kind), "\(kind)")
            #expect(
                presentation(for: .conclusionDetail(kind, entityId: "e1", ref: "R-1", title: nil)) == .conclusionDetail(kind),
                "\(kind)"
            )
        }
    }

    @Test func registryPresentationsAreKnown() {
        let project = ProjectKey(projectDir: projectDir)
        let registry = PlaceRegistry.standard
        let locations: [WorkspaceLocation] = [
            .sectionRoot(.sources),
            WorkspaceLocation(section: .sources, sourceId: "s1"),
            WorkspaceLocation(section: .sources, sourceId: "s1", graphId: "g-1", sourceSurface: .graph),
            WorkspaceLocation(
                section: .sources,
                sourceId: "s1",
                graphId: "g-1",
                subjectId: "sub-1",
                sourceSurface: .citationComposer
            ),
            .sectionRoot(.metadata),
            WorkspaceLocation(section: .metadata, fieldId: "f1"),
            .sectionRoot(.sourceTypes),
            WorkspaceLocation(section: .sourceTypes, typeId: "t1"),
            .sectionRoot(.properties),
            .sectionRoot(.persons),
            .sectionRoot(.events),
            .sectionRoot(.places),
            .sectionRoot(.organizations),
            .conclusionDetail(.person, entityId: "e1", ref: "PER-1", title: nil),
            .conclusionDetail(.event, entityId: "e1", ref: "EVT-1", title: "Fire at York"),
            .conclusionDetail(.place, entityId: "e1", ref: "PLC-1", title: "York"),
            .conclusionDetail(.organization, entityId: "e1", ref: "ORG-1", title: "Smith"),
        ]
        let known = Set(registry.allPresentations())
        for location in locations {
            guard let place = registry.resolve(location, project: project) else {
                Issue.record("Expected place for \(location)")
                continue
            }
            #expect(known.contains(place.presentation))
        }
        #expect(registry.allPresentations().count == 17)
    }
}