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
}